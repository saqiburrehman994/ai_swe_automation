require "rails_helper"

RSpec.describe AutomationRun, type: :model do
  it { is_expected.to have_many(:execution_logs).dependent(:destroy) }
  it { is_expected.to have_many(:retry_attempts).dependent(:destroy) }
  it { is_expected.to have_one(:processed_task) }
  it { is_expected.to validate_presence_of(:clickup_task_id) }

  it "defaults to pending status" do
    expect(create(:automation_run).status).to eq("pending")
  end

  it "defines the full workflow status enum" do
    expect(described_class.statuses.keys).to contain_exactly(
      "pending", "validating", "skipped", "branch_created", "claude_running",
      "quality_checks_running", "fixing", "quality_checks_failed", "pr_created",
      "notified", "completed", "failed"
    )
  end
end
