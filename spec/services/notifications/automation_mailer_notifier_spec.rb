require "rails_helper"

RSpec.describe Notifications::AutomationMailerNotifier do
  it "delivers the pr_ready mailer" do
    automation_run = create(:automation_run)

    expect(AutomationMailer).to receive(:pr_ready)
      .with(automation_run: automation_run, text: "hello")
      .and_return(instance_double(ActionMailer::MessageDelivery, deliver_now: true))

    described_class.call(automation_run: automation_run, text: "hello")
  end
end
