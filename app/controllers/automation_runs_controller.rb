class AutomationRunsController < ApplicationController
  def index
    @automation_runs = current_user.automation_runs.order(created_at: :desc).limit(50)
  end

  def show
    @automation_run = current_user.automation_runs.find(params.expect(:id))
    @execution_logs = @automation_run.execution_logs.order(:occurred_at)
    @retry_attempts = @automation_run.retry_attempts.order(:attempt_number)
  end
end
