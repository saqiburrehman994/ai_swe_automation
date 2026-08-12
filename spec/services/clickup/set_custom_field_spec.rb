require "rails_helper"

RSpec.describe Clickup::SetCustomField do
  let(:client) { instance_double(Clickup::Client) }

  it "POSTs the value to the given custom field" do
    expect(client).to receive(:post).with("/task/42/field/field_1", body: { value: "https://example.com/pr/1" })
    described_class.call(task_id: "42", value: "https://example.com/pr/1", field_id: "field_1", client: client)
  end
end
