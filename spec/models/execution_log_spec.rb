require "rails_helper"

RSpec.describe ExecutionLog, type: :model do
  it { is_expected.to belong_to(:automation_run) }
  it { is_expected.to validate_presence_of(:step) }
  it { is_expected.to define_enum_for(:level).with_values(debug: 0, info: 1, warn: 2, error: 3) }
end
