require "rails_helper"

RSpec.describe RetryAttempt, type: :model do
  it { is_expected.to belong_to(:automation_run) }
  it { is_expected.to validate_presence_of(:check_type) }

  it "enforces uniqueness of check_type per attempt per run at the database level" do
    run = create(:automation_run)
    create(:retry_attempt, automation_run: run, check_type: "rubocop", attempt_number: 1)

    expect do
      described_class.insert!({
                                automation_run_id: run.id, check_type: "rubocop", attempt_number: 1, passed: false
                              })
    end.to raise_error(ActiveRecord::RecordNotUnique)
  end
end
