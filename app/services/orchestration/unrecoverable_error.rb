module Orchestration
  # Raised for failures that cannot be resolved by retrying (bad auth, permission
  # errors, malformed CLI output). Fails the AutomationRun immediately.
  class UnrecoverableError < StandardError; end
end
