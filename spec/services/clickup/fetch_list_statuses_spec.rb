require "rails_helper"

RSpec.describe Clickup::FetchListStatuses do
  let(:client) { instance_double(Clickup::Client) }

  it "returns the status names configured on the list" do
    allow(client).to receive(:get).with("/list/100").and_return(
      "statuses" => [{ "status" => "to do" }, { "status" => "in progress" }, { "status" => "complete" }]
    )

    expect(described_class.call(list_id: "100", client: client)).to eq(["to do", "in progress", "complete"])
  end
end
