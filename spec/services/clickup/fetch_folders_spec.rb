require "rails_helper"

RSpec.describe Clickup::FetchFolders do
  let(:client) { instance_double(Clickup::Client) }

  it "returns folder id/name pairs for the given space" do
    allow(client).to receive(:get).with("/space/10/folder").and_return(
      "folders" => [{ "id" => "1", "name" => "Project 1" }, { "id" => "2", "name" => "Project 2" }]
    )

    expect(described_class.call(space_id: "10", client: client)).to eq(
      [{ id: "1", name: "Project 1" }, { id: "2", name: "Project 2" }]
    )
  end
end
