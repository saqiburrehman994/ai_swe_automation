class AutomationMailer < ApplicationMailer
  def pr_ready(automation_run:, text:)
    @automation_run = automation_run
    @text = text

    mail(
      to: ENV.fetch("NOTIFICATION_FALLBACK_EMAIL_TO"),
      from: ENV.fetch("NOTIFICATION_FALLBACK_EMAIL_FROM", "automation@example.com"),
      subject: "[ai_swe_automation] PR ready for review: #{automation_run.clickup_task_name}"
    )
  end
end
