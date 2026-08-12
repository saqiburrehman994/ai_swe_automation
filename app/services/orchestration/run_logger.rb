module Orchestration
  # Writes a step-by-step, queryable log for an AutomationRun (ExecutionLog rows)
  # alongside the normal Rails logger, so a run's history survives independent
  # of log file rotation and can be rendered in the read-only UI.
  class RunLogger
    def self.log(automation_run, step:, message:, level: :info, metadata: {})
      Rails.logger.public_send(level, "[AutomationRun##{automation_run.id}] [#{step}] #{message}")

      automation_run.execution_logs.create!(
        step: step,
        level: level,
        message: message,
        metadata: metadata,
        occurred_at: Time.current
      )
    end
  end
end
