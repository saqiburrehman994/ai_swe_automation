require "rails_helper"

RSpec.describe Clickup::UpdateTaskStatus do
  let(:client) { instance_double(Clickup::Client) }

  it "PUTs the given status to the task" do
    expect(client).to receive(:put).with("/task/42", body: { status: "In Review" })
    described_class.call(task_id: "42", status: "In Review", client: client)
  end
end
