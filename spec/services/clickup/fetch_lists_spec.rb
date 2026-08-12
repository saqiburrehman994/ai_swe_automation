require "rails_helper"

RSpec.describe Clickup::FetchLists do
  let(:client) { instance_double(Clickup::Client) }

  it "returns the folderless lists in the given space" do
    allow(client).to receive(:get).with("/space/10/list").and_return(
      "lists" => [{ "id" => "100", "name" => "Backlog" }]
    )

    expect(described_class.call(space_id: "10", client: client)).to eq([{ id: "100", name: "Backlog" }])
  end
end
