require "rails_helper"

RSpec.describe Clickup::FetchSpaces do
  let(:client) { instance_double(Clickup::Client) }

  it "returns space id/name pairs for the given workspace" do
    allow(client).to receive(:get).with("/team/1/space").and_return(
      "spaces" => [{ "id" => "10", "name" => "Engineering" }]
    )

    expect(described_class.call(workspace_id: "1", client: client)).to eq([{ id: "10", name: "Engineering" }])
  end
end
