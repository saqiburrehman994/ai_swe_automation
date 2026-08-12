module Orchestration
  # Raised when RunLock cannot be acquired because another run is in progress.
  class LockUnavailableError < StandardError; end
end
