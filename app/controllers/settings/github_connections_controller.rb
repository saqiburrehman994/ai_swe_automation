module Settings
  class GithubConnectionsController < ApplicationController
    include OauthStateVerification

    def show
      @github_connection = current_user.github_connection
    end

    def authorize
      state = generate_oauth_state(:github_oauth_state)
      redirect_to oauth_client.authorize_url(redirect_uri: callback_settings_github_connection_url, state: state),
                  allow_other_host: true
    end

    def callback
      return reject_invalid_oauth_state unless valid_oauth_state?(:github_oauth_state)

      github_user = Github::Client.new(token: exchanged_token).user
      replace_github_connection!(github_user)

      redirect_to edit_repo_settings_automation_config_path, notice: "Connected to GitHub as #{github_user.login}."
    rescue Github::OauthClient::Error, Orchestration::UnrecoverableError => e
      redirect_to settings_github_connection_path, alert: "Could not connect to GitHub: #{e.message}"
    end

    def destroy
      current_user.github_connection&.destroy
      redirect_to settings_automation_config_path, notice: "Disconnected from GitHub."
    end

    private

    # Memoized: GitHub authorization codes are single-use, so this must only
    # be exchanged once even though both #callback and
    # #replace_github_connection! need the resulting token.
    def exchanged_token
      @exchanged_token ||= oauth_client.exchange_code(
        code: params[:code], redirect_uri: callback_settings_github_connection_url
      )["access_token"]
    end

    def replace_github_connection!(github_user)
      current_user.github_connection&.destroy
      current_user.create_github_connection!(
        access_token: exchanged_token, github_login: github_user.login, github_user_id: github_user.id, status: "active"
      )
    end

    def oauth_client
      @oauth_client ||= Github::OauthClient.new
    end
  end
end
