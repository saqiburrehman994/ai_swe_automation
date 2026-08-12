module Orchestration
  # Shared exponential-backoff retry helper for external calls that don't have
  # their own retry middleware (the Claude CLI subprocess). HTTP clients
  # (ClickUp/GitHub/Slack) use this too when they hit a transient error.
  class Retryable
    DEFAULT_MAX_ATTEMPTS = 3
    DEFAULT_BASE_DELAY_SECONDS = 2

    def self.with_retries(max_attempts: DEFAULT_MAX_ATTEMPTS, base_delay: DEFAULT_BASE_DELAY_SECONDS)
      attempt = 1

      begin
        yield attempt
      rescue Orchestration::RecoverableError
        raise if attempt >= max_attempts

        sleep(base_delay * (2**(attempt - 1)))
        attempt += 1
        retry
      end
    end
  end
end
