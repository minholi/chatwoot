require 'rails_helper'

RSpec.describe Conversations::JourneyBackfill do
  subject(:backfill) { described_class.new }

  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:now) { Time.zone.parse('2026-12-03 12:00:00') }

  around { |example| travel_to(now) { example.run } }

  # Simula uma conversa criada antes da implantação: os callbacks já gravaram os marcos atuais.
  # rubocop:disable Rails/SkipsModelValidations
  def clear_journey(conversation)
    conversation.update_columns(
      journey_started_at: nil, journey_opened_at: nil, journey_first_human_reply_at: nil,
      journey_closed_at: nil, journey_bot_started_at: nil
    )
  end
  # rubocop:enable Rails/SkipsModelValidations

  it 'fills the queue entry and assignment of open conversations' do
    conversation = create(:conversation, account: account, inbox: inbox, assignee: agent)
    clear_journey(conversation)
    conversation.update_columns(waiting_since: now - 10.minutes, status_changed_at: now - 20.minutes) # rubocop:disable Rails/SkipsModelValidations

    backfill.perform
    conversation.reload

    expect(conversation.journey_started_at).to be_within(1.second).of(now - 20.minutes)
    expect(conversation.journey_opened_at).to be_within(1.second).of(now - 20.minutes)
  end

  it 'fills the first human reply when it happened after the queue entry' do
    conversation = create(:conversation, account: account, inbox: inbox, assignee: agent)
    clear_journey(conversation)
    # rubocop:disable Rails/SkipsModelValidations
    conversation.update_columns(
      status_changed_at: now - 20.minutes,
      waiting_since: now - 10.minutes,
      first_reply_created_at: now - 5.minutes
    )
    # rubocop:enable Rails/SkipsModelValidations

    backfill.perform

    expect(conversation.reload.journey_first_human_reply_at).to be_within(1.second).of(now - 5.minutes)
  end

  it 'fills the bot entry of pending conversations' do
    create(:agent_bot_inbox, inbox: inbox)
    conversation = create(:conversation, account: account, inbox: inbox)
    clear_journey(conversation)
    conversation.update_columns(status_changed_at: now - 15.minutes) # rubocop:disable Rails/SkipsModelValidations

    backfill.perform

    expect(conversation.reload.journey_bot_started_at).to be_within(1.second).of(now - 15.minutes)
  end

  it 'fills the resolution and keeps human evidence on resolved conversations' do
    conversation = create(:conversation, account: account, inbox: inbox, assignee: agent)
    clear_journey(conversation)
    conversation.update_columns(status: :resolved, status_changed_at: now - 5.minutes) # rubocop:disable Rails/SkipsModelValidations

    backfill.perform
    conversation.reload

    expect(conversation.journey_closed_at).to be_within(1.second).of(now - 5.minutes)
    expect(conversation.journey_started_at).to be_within(1.second).of(conversation.created_at)
  end

  it 'does not create a human journey for bot-only resolved conversations' do
    conversation = create(:conversation, account: account, inbox: inbox)
    clear_journey(conversation)
    conversation.update_columns(status: :resolved, status_changed_at: now - 5.minutes) # rubocop:disable Rails/SkipsModelValidations

    backfill.perform
    conversation.reload

    expect(conversation.journey_closed_at).to be_within(1.second).of(now - 5.minutes)
    expect(conversation.journey_started_at).to be_nil
  end

  it 'skips campaign conversations without human engagement' do
    campaign = create(:campaign, account: account, inbox: inbox)
    conversation = create(:conversation, account: account, inbox: inbox, campaign: campaign)
    clear_journey(conversation)

    backfill.perform

    expect(conversation.reload.journey_started_at).to be_nil
  end

  it 'counts the rows without persisting them in dry run mode' do
    conversation = create(:conversation, account: account, inbox: inbox)
    clear_journey(conversation)

    counts = described_class.new(dry_run: true).perform

    expect(counts[:open]).to eq(1)
    expect(conversation.reload.journey_started_at).to be_nil
  end
end
