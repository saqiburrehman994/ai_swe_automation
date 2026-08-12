module Orchestration
  # Raised for transient failures worth retrying (timeouts, 429/5xx, flaky subprocess).
  class RecoverableError < StandardError; end
end
