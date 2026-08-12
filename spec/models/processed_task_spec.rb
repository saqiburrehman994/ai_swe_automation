require "rails_helper"

RSpec.describe ProcessedTask, type: :model do
  it { is_expected.to belong_to(:automation_run).optional }
  it { is_expected.to validate_presence_of(:clickup_task_id) }

  it "enforces uniqueness on clickup_task_id scoped to user" do
    user = create(:user)
    create(:processed_task, clickup_task_id: "task_1", user: user)
    duplicate = build(:processed_task, clickup_task_id: "task_1", user: user)

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:clickup_task_id]).to be_present
  end

  it "allows the same clickup_task_id for different users" do
    create(:processed_task, clickup_task_id: "task_1", user: create(:user))
    duplicate = build(:processed_task, clickup_task_id: "task_1", user: create(:user))

    expect(duplicate).to be_valid
  end

  it "enforces uniqueness at the database level too" do
    user = create(:user)
    create(:processed_task, clickup_task_id: "task_1", user: user)

    expect do
      described_class.insert!({ clickup_task_id: "task_1", status: 0, user_id: user.id })
    end.to raise_error(ActiveRecord::RecordNotUnique)
  end
end
