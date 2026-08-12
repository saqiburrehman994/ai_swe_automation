# Signs a user into the session for request specs, mirroring how a browser
# would authenticate via SessionsController#create.
module AuthenticationHelper
  def sign_in(user)
    post session_path, params: { email: user.email, password: user.password }
  end
end

RSpec.configure do |config|
  config.include AuthenticationHelper, type: :request
end
