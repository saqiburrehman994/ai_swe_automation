# Shared CSRF-state generation/verification for the hand-rolled GitHub and
# ClickUp OAuth authorization-code flows (redirect -> code -> exchange).
module OauthStateVerification
  extend ActiveSupport::Concern

  private

  def generate_oauth_state(session_key)
    state = SecureRandom.hex(24)
    session[session_key] = state
    state
  end

  def valid_oauth_state?(session_key)
    expected = session.delete(session_key)
    expected.present? && ActiveSupport::SecurityUtils.secure_compare(expected, params[:state].to_s)
  end

  def reject_invalid_oauth_state
    redirect_to settings_automation_config_path,
                alert: "OAuth request expired or was tampered with — please try connecting again."
  end
end
