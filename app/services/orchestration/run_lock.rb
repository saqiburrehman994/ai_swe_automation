module Orchestration
  # Redis-based mutual-exclusion lock. Keyed per user (each user has their
  # own workspace now — see Git::WorkspaceManager) so separate users' runs
  # never block each other; the default key remains available for callers
  # that don't need per-user scoping. Belt-and-suspenders behind the
  # primary defense (a Sidekiq queue with concurrency > 1 but bounded) — it
  # also covers console/perform_now invocations.
  class RunLock
    LOCK_KEY = "ai_swe_automation:run_lock".freeze

    RELEASE_SCRIPT = <<~LUA.freeze
      if redis.call("get", KEYS[1]) == ARGV[1] then
        return redis.call("del", KEYS[1])
      else
        return 0
      end
    LUA

    def self.with_lock(lock_key: LOCK_KEY, ttl_seconds: ENV.fetch("AUTOMATION_LOCK_TTL_SECONDS", 2700).to_i)
      token = SecureRandom.uuid
      acquired = redis.set(lock_key, token, nx: true, ex: ttl_seconds)
      raise Orchestration::LockUnavailableError, "automation run already in progress" unless acquired

      begin
        yield
      ensure
        redis.eval(RELEASE_SCRIPT, keys: [lock_key], argv: [token])
      end
    end

    def self.redis
      @redis ||= Redis.new(url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0"))
    end
  end
end
