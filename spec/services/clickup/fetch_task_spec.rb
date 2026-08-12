require "rails_helper"

RSpec.describe Clickup::FetchTask do
  let(:client) { instance_double(Clickup::Client) }

  it "fetches the task by id and wraps it" do
    allow(client).to receive(:get).with("/task/42").and_return("id" => "42", "name" => "Fix bug")

    task = described_class.call("42", client: client)

    expect(task.id).to eq("42")
    expect(task.name).to eq("Fix bug")
  end
end
