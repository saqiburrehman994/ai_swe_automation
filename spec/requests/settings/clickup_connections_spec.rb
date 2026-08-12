require "rails_helper"

RSpec.describe "Settings::ClickupConnections", type: :request do
  let(:user) { create(:user) }
  let(:oauth_client) { instance_double(Clickup::OauthClient) }

  before do
    sign_in(user)
    allow(Clickup::OauthClient).to receive(:new).and_return(oauth_client)
    allow(oauth_client).to receive(:authorize_url).with(redirect_uri: anything, state: anything)
                                                  .and_return("https://app.clickup.com/api?state=abc")
  end

  describe "GET /settings/clickup_connection/authorize" do
    it "redirects to ClickUp's authorize URL and stores a CSRF state in the session" do
      allow(oauth_client).to receive(:authorize_url).with(redirect_uri: anything, state: anything)
                                                    .and_return("https://app.clickup.com/api?state=abc")

      get authorize_settings_clickup_connection_path

      expect(response).to redirect_to("https://app.clickup.com/api?state=abc")
    end
  end

  describe "GET /settings/clickup_connection/callback" do
    it "exchanges the code, fetches the profile, and creates a connection" do
      get authorize_settings_clickup_connection_path
      state = session[:clickup_oauth_state]

      allow(oauth_client).to receive(:exchange_code).with(code: "abc123")
                                                    .and_return({ "access_token" => "cu_secret" })
      allow(Clickup::Client).to receive(:new).with(token: "cu_secret", auth_scheme: :oauth)
                                             .and_return(instance_double(Clickup::Client,
                                                                         get: { "user" => { "id" => 9,
                                                                                            "username" => "cuuser" } }))

      expect do
        get callback_settings_clickup_connection_path, params: { code: "abc123", state: state }
      end.to change(ClickupConnection, :count).by(1)

      connection = user.reload.clickup_connection
      expect(connection.access_token).to eq("cu_secret")
      expect(connection.clickup_username).to eq("cuuser")
      expect(response).to redirect_to(edit_workspace_settings_automation_config_path)
    end

    it "rejects a mismatched state without creating a connection" do
      expect do
        get callback_settings_clickup_connection_path, params: { code: "abc123", state: "wrong" }
      end.not_to change(ClickupConnection, :count)

      expect(response).to redirect_to(settings_automation_config_path)
    end
  end

  describe "DELETE /settings/clickup_connection" do
    it "removes the user's connection" do
      create(:clickup_connection, user: user)

      expect { delete settings_clickup_connection_path }.to change(ClickupConnection, :count).by(-1)
      expect(response).to redirect_to(settings_automation_config_path)
    end
  end
end
