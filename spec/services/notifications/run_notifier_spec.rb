require "rails_helper"

RSpec.describe Notifications::RunNotifier do
  let(:automation_run) { create(:automation_run) }

  it "uses Slack when SLACK_WEBHOOK_URL is configured" do
    with_env("SLACK_WEBHOOK_URL" => "https://hooks.slack.com/services/xyz") do
      expect(Notifications::SlackNotifier).to receive(:call).with(text: "hello")
      described_class.call(automation_run: automation_run, text: "hello")
    end
  end

  it "falls back to email when no Slack webhook is configured" do
    with_env("SLACK_WEBHOOK_URL" => nil) do
      expect(Notifications::AutomationMailerNotifier).to receive(:call).with(automation_run: automation_run,
                                                                             text: "hello")
      described_class.call(automation_run: automation_run, text: "hello")
    end
  end
end
