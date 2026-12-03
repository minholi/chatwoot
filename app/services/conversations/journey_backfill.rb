# Preenche os marcos da jornada para conversas que já existiam antes da implantação.
# Só usa dados disponíveis (waiting_since, status_changed_at, first_reply_created_at) para o card "Agora" e para o
# contador de finalizados. As médias históricas não são reconstruídas: para essas conversas, as etapas que não têm
# marco confiável ficam vazias.
class Conversations::JourneyBackfill
  BATCH_SIZE = 500

  def initialize(dry_run: false)
    @dry_run = dry_run
    @counts = Hash.new(0)
  end

  def perform
    backfill_open_conversations
    backfill_pending_conversations
    backfill_resolved_conversations
    counts
  end

  private

  attr_reader :dry_run, :counts

  def backfill_open_conversations
    each_batch(Conversation.where(status: :open, journey_started_at: nil)) do |conversation|
      if untouchable_campaign?(conversation)
        counts[:skipped] += 1
        next
      end

      started_at = conversation.status_changed_at || conversation.waiting_since || conversation.created_at
      attributes = { journey_started_at: started_at }
      attributes[:journey_opened_at] = started_at if conversation.assignee_id.present?
      add_first_reply(attributes, conversation, started_at)
      update(conversation, attributes, :open)
    end
  end

  def backfill_pending_conversations
    each_batch(Conversation.where(status: :pending, journey_bot_started_at: nil)) do |conversation|
      bot_started_at = conversation.status_changed_at || conversation.created_at
      update(conversation, { journey_bot_started_at: bot_started_at }, :pending)
    end
  end

  def backfill_resolved_conversations
    each_batch(Conversation.where(status: :resolved, journey_closed_at: nil)) do |conversation|
      attributes = { journey_closed_at: conversation.status_changed_at || conversation.created_at }
      attributes[:journey_started_at] = conversation.created_at if human_evidence?(conversation)
      update(conversation, attributes, :resolved)
    end
  end

  def add_first_reply(attributes, conversation, started_at)
    first_reply_at = conversation.first_reply_created_at
    return if first_reply_at.blank? || first_reply_at < started_at

    attributes[:journey_first_human_reply_at] = first_reply_at
  end

  # Campanha sem atribuição nem resposta humana é disparo em massa, não fila de atendimento.
  def untouchable_campaign?(conversation)
    conversation.campaign_id.present? && conversation.assignee_id.blank? && conversation.first_reply_created_at.blank?
  end

  def human_evidence?(conversation)
    conversation.assignee_id.present? || conversation.first_reply_created_at.present?
  end

  def each_batch(scope, &)
    scope.in_batches(of: BATCH_SIZE) do |batch|
      batch.each(&)
    end
  end

  def update(conversation, attributes, kind)
    counts[kind] += 1
    return if dry_run

    # rubocop:disable Rails/SkipsModelValidations
    conversation.update_columns(attributes)
    # rubocop:enable Rails/SkipsModelValidations
  end
end
