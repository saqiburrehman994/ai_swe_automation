require "rails_helper"

RSpec.describe "Settings::GithubConnections", type: :request do
  let(:user) { create(:user) }
  let(:oauth_client) { instance_double(Github::OauthClient) }

  before do
    sign_in(user)
    allow(Github::OauthClient).to receive(:new).and_return(oauth_client)
    allow(oauth_client).to receive(:authorize_url).with(redirect_uri: anything, state: anything)
                                                  .and_return("https://github.com/login/oauth/authorize?state=abc")
  end

  describe "GET /settings/github_connection/authorize" do
    it "redirects to GitHub's authorize URL and stores a CSRF state in the session" do
      allow(oauth_client).to receive(:authorize_url).with(redirect_uri: anything, state: anything)
                                                    .and_return("https://github.com/login/oauth/authorize?state=abc")

      get authorize_settings_github_connection_path

      expect(response).to redirect_to("https://github.com/login/oauth/authorize?state=abc")
    end
  end

  describe "GET /settings/github_connection/callback" do
    it "exchanges the code, fetches the profile, and creates a connection" do
      get authorize_settings_github_connection_path
      state = session[:github_oauth_state]

      github_user = double("octokit_user", login: "octocat", id: 1)
      allow(oauth_client).to receive(:exchange_code).with(code: "abc123", redirect_uri: anything)
                                                    .and_return({ "access_token" => "gho_secret" })
      allow(Github::Client).to receive(:new).with(token: "gho_secret")
                                            .and_return(instance_double(Github::Client, user: github_user))

      expect do
        get callback_settings_github_connection_path, params: { code: "abc123", state: state }
      end.to change(GithubConnection, :count).by(1)

      connection = user.reload.github_connection
      expect(connection.access_token).to eq("gho_secret")
      expect(connection.github_login).to eq("octocat")
      expect(response).to redirect_to(edit_repo_settings_automation_config_path)
    end

    it "rejects a mismatched state without creating a connection" do
      expect do
        get callback_settings_github_connection_path, params: { code: "abc123", state: "wrong" }
      end.not_to change(GithubConnection, :count)

      expect(response).to redirect_to(settings_automation_config_path)
    end

    it "shows an error and does not create a connection when the exchange fails" do
      get authorize_settings_github_connection_path
      state = session[:github_oauth_state]
      allow(oauth_client).to receive(:exchange_code).and_raise(Github::OauthClient::Error, "bad code")

      expect do
        get callback_settings_github_connection_path, params: { code: "bad", state: state }
      end.not_to change(GithubConnection, :count)

      expect(response).to redirect_to(settings_github_connection_path)
    end
  end

  describe "DELETE /settings/github_connection" do
    it "removes the user's connection" do
      create(:github_connection, user: user)

      expect { delete settings_github_connection_path }.to change(GithubConnection, :count).by(-1)
      expect(response).to redirect_to(settings_automation_config_path)
    end
  end
end
