require "rails_helper"

RSpec.describe ClickupConnection, type: :model do
  it { is_expected.to belong_to(:user) }
  it { is_expected.to validate_presence_of(:access_token) }

  it "encrypts the access token at rest" do
    connection = create(:clickup_connection, access_token: "super-secret-token")

    raw_value = ActiveRecord::Base.connection.select_value(
      "SELECT access_token FROM clickup_connections WHERE id = #{connection.id}"
    )

    expect(raw_value).not_to include("super-secret-token")
    expect(connection.reload.access_token).to eq("super-secret-token")
  end
end
