require "rails_helper"

RSpec.describe GithubConnection, type: :model do
  it { is_expected.to belong_to(:user) }
  it { is_expected.to validate_presence_of(:access_token) }
  it { is_expected.to validate_presence_of(:github_login) }

  it "encrypts the access token at rest" do
    connection = create(:github_connection, access_token: "super-secret-token")

    raw_value = ActiveRecord::Base.connection.select_value(
      "SELECT access_token FROM github_connections WHERE id = #{connection.id}"
    )

    expect(raw_value).not_to include("super-secret-token")
    expect(connection.reload.access_token).to eq("super-secret-token")
  end

  describe "#needs_reconnect?" do
    it "is true when status is needs_reconnect" do
      connection = build(:github_connection, status: "needs_reconnect")
      expect(connection.needs_reconnect?).to be true
    end

    it "is false when status is active" do
      connection = build(:github_connection, status: "active")
      expect(connection.needs_reconnect?).to be false
    end
  end
end
