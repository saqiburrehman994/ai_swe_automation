module Settings
  class ClickupConnectionsController < ApplicationController
    include OauthStateVerification

    def show
      @clickup_connection = current_user.clickup_connection
    end

    def authorize
      state = generate_oauth_state(:clickup_oauth_state)
      redirect_to oauth_client.authorize_url(redirect_uri: callback_settings_clickup_connection_url, state: state),
                  allow_other_host: true
    end

    def callback
      return reject_invalid_oauth_state unless valid_oauth_state?(:clickup_oauth_state)

      clickup_user = Clickup::Client.new(token: exchanged_token, auth_scheme: :oauth).get("/user")["user"]
      replace_clickup_connection!(clickup_user)

      redirect_to edit_workspace_settings_automation_config_path,
                  notice: "Connected to ClickUp as #{clickup_user['username']}."
    rescue Clickup::OauthClient::Error, Orchestration::UnrecoverableError => e
      redirect_to settings_clickup_connection_path, alert: "Could not connect to ClickUp: #{e.message}"
    end

    def destroy
      current_user.clickup_connection&.destroy
      redirect_to settings_automation_config_path, notice: "Disconnected from ClickUp."
    end

    private

    # Memoized: ClickUp authorization codes are single-use.
    def exchanged_token
      @exchanged_token ||= oauth_client.exchange_code(code: params[:code])["access_token"]
    end

    def replace_clickup_connection!(clickup_user)
      current_user.clickup_connection&.destroy
      current_user.create_clickup_connection!(
        access_token: exchanged_token, clickup_user_id: clickup_user["id"],
        clickup_username: clickup_user["username"], status: "active"
      )
    end

    def oauth_client
      @oauth_client ||= Clickup::OauthClient.new
    end
  end
end
