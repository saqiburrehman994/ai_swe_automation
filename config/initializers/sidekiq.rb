Sidekiq.configure_server do |config|
  config.redis = { url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0") }

  # Each user now automates against their own workspace (Git::WorkspaceManager),
  # so there's no shared working directory forcing global serialization —
  # concurrency is bounded rather than 1. Orchestration::RunLock still
  # serializes runs *within* the same user via a per-user lock key.
  config.capsule("automation") do |cap|
    cap.concurrency = ENV.fetch("AUTOMATION_QUEUE_CONCURRENCY", 5).to_i
    cap.queues = %w[automation]
  end
end

Sidekiq.configure_client do |config|
  config.redis = { url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0") }
end
