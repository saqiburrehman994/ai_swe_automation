if Sidekiq.server?
  schedule_file = Rails.root.join("config/schedule.yml")

  Sidekiq::Cron::Job.load_from_hash(YAML.load(ERB.new(File.read(schedule_file)).result)) if File.exist?(schedule_file)
end
