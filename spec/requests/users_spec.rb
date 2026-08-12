require "rails_helper"

RSpec.describe "Users", type: :request do
  describe "POST /users" do
    it "creates an account and signs the user in" do
      expect do
        post users_path, params: { user: { email: "new@example.com", password: "password123", name: "New Person" } }
      end.to change(User, :count).by(1)

      expect(response).to redirect_to(settings_automation_config_path)
    end

    it "re-renders with errors for an invalid submission" do
      expect do
        post users_path, params: { user: { email: "not-an-email", password: "short" } }
      end.not_to change(User, :count)

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end
end
