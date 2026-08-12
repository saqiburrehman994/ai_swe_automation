require "rails_helper"

RSpec.describe AutomationMailer, type: :mailer do
  describe "#pr_ready" do
    let(:automation_run) do
      create(:automation_run, clickup_task_name: "Fix bug", pr_url: "https://github.com/org/repo/pull/1")
    end

    let(:mail) do
      with_env("NOTIFICATION_FALLBACK_EMAIL_TO" => "team@example.com") do
        described_class.pr_ready(automation_run: automation_run, text: "PR ready for review").deliver_now
      end
    end

    it "delivers to the configured fallback address" do
      expect(mail.to).to eq(["team@example.com"])
    end

    it "includes the task name in the subject" do
      expect(mail.subject).to include("Fix bug")
    end

    it "includes the PR link in the body" do
      expect(mail.body.encoded).to include("https://github.com/org/repo/pull/1")
    end
  end
end
