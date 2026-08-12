require "rails_helper"

RSpec.describe Clickup::TaskEligibilityChecker do
  let(:blocking_tags) { ["needs clarification", "blocked"] }

  def task_with(description:, tags: [])
    Clickup::Task.new(raw: {
                        "id" => "1", "name" => "Task", "text_content" => description,
                        "tags" => tags.map { |t| { "name" => t } }
                      })
  end

  it "is eligible when description is substantial and untagged" do
    result = described_class.call(task_with(description: "A" * 30), blocking_tags: blocking_tags)
    expect(result.eligible?).to be true
  end

  it "is ineligible when description is missing or too short" do
    result = described_class.call(task_with(description: "too short"), blocking_tags: blocking_tags)
    expect(result.eligible?).to be false
    expect(result.reason).to include("description")
  end

  it "is ineligible when tagged as blocked" do
    result = described_class.call(task_with(description: "A" * 30, tags: ["Blocked"]), blocking_tags: blocking_tags)
    expect(result.eligible?).to be false
    expect(result.reason).to match(/blocked/i)
  end
end
