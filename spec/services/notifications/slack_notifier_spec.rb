require "rails_helper"

RSpec.describe Notifications::SlackNotifier do
  it "posts the text to the webhook URL" do
    stub_request(:post, "https://hooks.slack.com/services/xyz")
      .with(body: { text: "PR ready" }.to_json)
      .to_return(status: 200, body: "ok")

    described_class.call(text: "PR ready", webhook_url: "https://hooks.slack.com/services/xyz")

    expect(WebMock).to have_requested(:post, "https://hooks.slack.com/services/xyz")
  end

  it "raises RecoverableError on a non-2xx response, retrying first" do
    stub_request(:post, "https://hooks.slack.com/services/xyz").to_return(status: 500)

    expect do
      described_class.call(text: "PR ready", webhook_url: "https://hooks.slack.com/services/xyz")
    end.to raise_error(Orchestration::RecoverableError)

    expect(WebMock).to have_requested(:post, "https://hooks.slack.com/services/xyz").times(3)
  end
end
