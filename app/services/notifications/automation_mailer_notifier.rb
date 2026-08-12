module Notifications
  class AutomationMailerNotifier
    def self.call(automation_run:, text:)
      AutomationMailer.pr_ready(automation_run: automation_run, text: text).deliver_now
    end
  end
end
