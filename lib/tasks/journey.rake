namespace :journey do
  desc 'Backfill human journey timestamps for conversations that existed before the feature deploy'
  task backfill: :environment do
    dry_run = ActiveModel::Type::Boolean.new.cast(ENV.fetch('DRY_RUN', nil)).present?
    counts = Conversations::JourneyBackfill.new(dry_run: dry_run).perform

    puts "#{dry_run ? '[dry run] ' : ''}Journey backfill: #{counts.inspect}"
  end
end
