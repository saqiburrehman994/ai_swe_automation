require "rails_helper"

RSpec.describe "AutomationRuns", type: :request do
  describe "GET /automation_runs" do
    it "redirects to sign in when not authenticated" do
      get automation_runs_path
      expect(response).to redirect_to(new_session_path)
    end

    it "lists recent runs for the signed-in user" do
      user = create(:user)
      sign_in(user)
      run = create(:automation_run, clickup_task_name: "Fix login bug", user: user)

      get automation_runs_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Fix login bug")
      expect(response.body).to include(automation_run_path(run))
    end
  end

  describe "GET /automation_runs/:id" do
    it "shows the run's execution log and retry history" do
      user = create(:user)
      sign_in(user)
      run = create(:automation_run, clickup_task_name: "Fix login bug", user: user)
      create(:execution_log, automation_run: run, step: "run_started", message: "kicked off")
      create(:retry_attempt, automation_run: run, check_type: "rubocop", attempt_number: 1, passed: true)

      get automation_run_path(run)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("run_started")
      expect(response.body).to include("rubocop")
    end
  end
end
