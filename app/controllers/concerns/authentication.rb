# Cookie-session-based login, replacing the old shared HTTP Basic Auth gate.
# Every controller requires a signed-in user by default; opt out per
# controller with `allow_unauthenticated_access`.
module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :require_login
    helper_method :current_user
  end

  class_methods do
    def allow_unauthenticated_access(**)
      skip_before_action(:require_login, **)
    end
  end

  private

  def current_user
    return @current_user if defined?(@current_user)

    @current_user = User.find_by(id: session[:user_id])
  end

  def require_login
    redirect_to new_session_path, alert: "Please sign in to continue." unless current_user
  end

  def log_in(user)
    reset_session
    session[:user_id] = user.id
  end

  def log_out
    reset_session
  end
end
