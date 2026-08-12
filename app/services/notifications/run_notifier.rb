module Notifications
  # Single entry point for "PR is ready for review" / "run failed" notices.
  # Picks Slack when a webhook URL is configured, otherwise falls back to
  # email — matching the proposal's "Slack (or email)" requirement.
  class RunNotifier
    def self.call(automation_run:, text:)
      new(automation_run: automation_run, text: text).call
    end

    def initialize(automation_run:, text:)
      @automation_run = automation_run
      @text = text
    end

    def call
      if ENV["SLACK_WEBHOOK_URL"].present?
        Notifications::SlackNotifier.call(text: @text)
      else
        Notifications::AutomationMailerNotifier.call(automation_run: @automation_run, text: @text)
      end
    end
  end
end
