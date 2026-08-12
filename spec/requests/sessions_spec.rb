require "rails_helper"

RSpec.describe "Sessions", type: :request do
  describe "POST /session" do
    it "signs in with correct credentials" do
      user = create(:user, password: "correcthorse")

      post session_path, params: { email: user.email, password: "correcthorse" }

      expect(response).to redirect_to(root_path)
      follow_redirect!
      expect(response.body).not_to include("Sign in")
    end

    it "rejects incorrect credentials" do
      create(:user, email: "person@example.com", password: "correcthorse")

      post session_path, params: { email: "person@example.com", password: "wrong" }

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "DELETE /session" do
    it "signs the user out" do
      user = create(:user)
      sign_in(user)

      delete session_path

      expect(response).to redirect_to(new_session_path)
      get automation_runs_path
      expect(response).to redirect_to(new_session_path)
    end
  end
end
