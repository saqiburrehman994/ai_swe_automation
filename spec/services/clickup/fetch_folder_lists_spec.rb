require "rails_helper"

RSpec.describe Clickup::FetchFolderLists do
  let(:client) { instance_double(Clickup::Client) }

  it "returns the lists within the given folder" do
    allow(client).to receive(:get).with("/folder/1/list").and_return(
      "lists" => [{ "id" => "200", "name" => "Sprint 1" }]
    )

    expect(described_class.call(folder_id: "1", client: client)).to eq([{ id: "200", name: "Sprint 1" }])
  end
end
