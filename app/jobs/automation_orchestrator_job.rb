# Runs the full automation workflow for one ClickUp task, for one user.
# Retries already happen inside AutomationOrchestrator (transient HTTP/CLI
# errors) and through its bounded quality-check fix loop, so Sidekiq-level
# retries are disabled here — blindly re-running the whole job on failure
# risks duplicate branches/PRs. A failed run needs a manual re-trigger.
class AutomationOrchestratorJob < ApplicationJob
  queue_as :automation
  sidekiq_options retry: false

  def perform(clickup_task_id:, user_id:)
    user = User.find(user_id)
    Orchestration::AutomationOrchestrator.new(clickup_task_id: clickup_task_id, user: user).call
  end
end
