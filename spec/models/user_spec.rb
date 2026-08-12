require "rails_helper"

RSpec.describe User, type: :model do
  it { is_expected.to have_secure_password }
  it { is_expected.to have_one(:github_connection).dependent(:destroy) }
  it { is_expected.to have_one(:clickup_connection).dependent(:destroy) }
  it { is_expected.to have_one(:automation_config).dependent(:destroy) }

  it { is_expected.to validate_presence_of(:email) }

  it "rejects a duplicate email" do
    create(:user, email: "taken@example.com")
    user = build(:user, email: "taken@example.com")
    expect(user).not_to be_valid
  end

  it "normalizes email to a stripped, downcased form" do
    user = build(:user, email: " Person@Example.com ")
    user.valid?
    expect(user.email).to eq("person@example.com")
  end

  it "rejects an invalid email format" do
    user = build(:user, email: "not-an-email")
    expect(user).not_to be_valid
  end

  it "requires a password of at least 8 characters" do
    user = build(:user, password: "short")
    expect(user).not_to be_valid
  end
end
