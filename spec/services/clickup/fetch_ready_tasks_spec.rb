require "rails_helper"

RSpec.describe Clickup::FetchReadyTasks do
  let(:client) { instance_double(Clickup::Client) }

  def raw_task(id, status:, priority:)
    { "id" => id, "name" => "Task #{id}", "status" => { "status" => status },
      "priority" => { "orderindex" => priority } }
  end

  it "returns only ready tasks, highest priority first" do
    allow(client).to receive(:get).with("/list/list_1/task", hash_including(:query)).and_return(
      "tasks" => [
        raw_task("1", status: "Ready", priority: 3),
        raw_task("2", status: "In Progress", priority: 1),
        raw_task("3", status: "Ready", priority: 1)
      ]
    )

    tasks = described_class.call(list_id: "list_1", ready_status: "Ready", client: client)

    expect(tasks.map(&:id)).to eq(%w[3 1])
  end

  it "sorts tasks without a priority last" do
    allow(client).to receive(:get).and_return(
      "tasks" => [
        { "id" => "1", "name" => "No priority", "status" => { "status" => "Ready" }, "priority" => nil },
        raw_task("2", status: "Ready", priority: 1)
      ]
    )

    tasks = described_class.call(list_id: "list_1", ready_status: "Ready", client: client)

    expect(tasks.map(&:id)).to eq(%w[2 1])
  end
end
