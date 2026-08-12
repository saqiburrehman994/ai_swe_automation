# Runs on a recurring cron schedule (config/schedule.yml, via sidekiq-cron).
# Fans out over every user with a complete, enabled AutomationConfig and an
# active ClickUp connection, picks each user's highest-priority eligible
# ClickUp task, and hands it off to the orchestrator. Does not touch the
# target repo or acquire RunLock itself — AutomationOrchestrator owns that.
class SchedulerJob < ApplicationJob
  queue_as :scheduling

  def perform
    eligible_users.find_each { |user| process_user(user) }
  end

  private

  def eligible_users
    User.joins(:automation_config).merge(AutomationConfig.where(enabled: true))
  end

  def process_user(user)
    config = user.automation_config
    return unless config.complete?
    return unless user.clickup_connection&.status == "active"

    task = find_eligible_task(user, config)
    task ? enqueue_orchestrator(user, task) : log_no_eligible_task(user)
  rescue Clickup::Client::UnauthorizedError
    user.clickup_connection.update!(status: "needs_reconnect")
    Rails.logger.warn("[SchedulerJob] ClickUp connection for user #{user.id} needs reconnecting")
  end

  def enqueue_orchestrator(user, task)
    Rails.logger.info("[SchedulerJob] selected ClickUp task #{task.id} (#{task.name}) for user #{user.id}")
    AutomationOrchestratorJob.perform_later(clickup_task_id: task.id, user_id: user.id)
  end

  def find_eligible_task(user, config)
    client = Clickup::Client.new(token: user.clickup_connection.access_token, auth_scheme: :oauth)
    ready_tasks = Clickup::FetchReadyTasks.call(list_id: config.clickup_list_id,
                                                ready_status: config.clickup_ready_status, client: client)

    ready_tasks.find { |candidate| eligible_and_unprocessed?(candidate, user, config) }
  end

  def eligible_and_unprocessed?(candidate, user, config)
    !ProcessedTask.exists?(clickup_task_id: candidate.id, user_id: user.id) &&
      Clickup::TaskEligibilityChecker.call(candidate, blocking_tags: config.blocking_tags).eligible?
  end

  def log_no_eligible_task(user)
    Rails.logger.info("[SchedulerJob] no eligible ClickUp task found for user #{user.id}")
  end
end
