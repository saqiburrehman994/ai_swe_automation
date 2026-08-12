require "rails_helper"

RSpec.describe Clickup::FetchWorkspaces do
  let(:client) { instance_double(Clickup::Client) }

  it "returns workspace id/name pairs" do
    allow(client).to receive(:get).with("/team").and_return(
      "teams" => [{ "id" => "1", "name" => "Acme" }, { "id" => "2", "name" => "Beta" }]
    )

    expect(described_class.call(client: client)).to eq([{ id: "1", name: "Acme" }, { id: "2", name: "Beta" }])
  end
end
