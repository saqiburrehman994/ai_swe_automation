require "rails_helper"

RSpec.describe Clickup::AddTaskComment do
  let(:client) { instance_double(Clickup::Client) }

  it "POSTs the comment text to the task" do
    expect(client).to receive(:post).with("/task/42/comment", body: { comment_text: "PR ready: https://example.com" })
    described_class.call(task_id: "42", comment_text: "PR ready: https://example.com", client: client)
  end
end
