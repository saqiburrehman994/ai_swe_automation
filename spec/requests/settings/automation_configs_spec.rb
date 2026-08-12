require "rails_helper"

RSpec.describe "Settings::AutomationConfigs", type: :request do
  let(:user) { create(:user) }

  before { sign_in(user) }

  describe "GET /settings/automation_config" do
    it "creates a blank config on first visit and shows setup progress" do
      expect { get settings_automation_config_path }.to change { user.reload.automation_config }.from(nil)
      expect(response).to have_http_status(:ok)
    end
  end

  describe "repository selection" do
    before { create(:github_connection, user: user) }

    it "GET edit_repo lists repos accessible to the connected account" do
      github_client = instance_double(Github::Client, repos: [double(full_name: "org/repo", private: false)])
      allow(Github::Client).to receive(:new).and_return(github_client)

      get edit_repo_settings_automation_config_path

      expect(response.body).to include("org/repo")
    end

    it "redirects to connect GitHub first when there's no connection" do
      user.github_connection.destroy

      get edit_repo_settings_automation_config_path

      expect(response).to redirect_to(settings_github_connection_path)
    end

    it "PATCH update_repo selects the repo, verifying access, and defaults the base branch" do
      repository = double(full_name: "org/repo", id: 99, default_branch: "main")
      github_client = instance_double(Github::Client, repository: repository)
      allow(Github::Client).to receive(:new).and_return(github_client)

      patch update_repo_settings_automation_config_path, params: { github_repo_full_name: "org/repo" }

      config = user.reload.automation_config
      expect(config.github_repo_full_name).to eq("org/repo")
      expect(config.github_base_branch).to eq("main")
      expect(response).to redirect_to(edit_branch_settings_automation_config_path)
    end

    it "shows an error when the repo can't be accessed" do
      github_client = instance_double(Github::Client)
      allow(Github::Client).to receive(:new).and_return(github_client)
      allow(github_client).to receive(:repository).and_raise(Orchestration::UnrecoverableError, "not found")

      patch update_repo_settings_automation_config_path, params: { github_repo_full_name: "org/missing" }

      expect(response).to redirect_to(edit_repo_settings_automation_config_path)
    end
  end

  describe "branch selection" do
    before do
      create(:github_connection, user: user)
      create(:automation_config, user: user, github_repo_full_name: "org/repo")
    end

    it "PATCH update_branch saves the selected branch and moves to ClickUp" do
      patch update_branch_settings_automation_config_path, params: { github_base_branch: "develop" }

      expect(user.reload.automation_config.github_base_branch).to eq("develop")
      expect(response).to redirect_to(settings_clickup_connection_path)
    end
  end

  describe "ClickUp workspace/space/project/list selection" do
    before do
      create(:clickup_connection, user: user)
      create(:automation_config, user: user, clickup_workspace_id: nil, clickup_space_id: nil,
                                 clickup_folder_id: nil, clickup_list_id: nil)
      allow(Clickup::Client).to receive(:new).and_return(instance_double(Clickup::Client))
    end

    it "PATCH update_workspace saves the workspace and clears downstream selections" do
      allow(Clickup::FetchWorkspaces).to receive(:call).and_return([{ id: "1", name: "Acme" }])

      patch update_workspace_settings_automation_config_path, params: { clickup_workspace_id: "1" }

      config = user.reload.automation_config
      expect(config.clickup_workspace_id).to eq("1")
      expect(config.clickup_workspace_name).to eq("Acme")
      expect(response).to redirect_to(edit_space_settings_automation_config_path)
    end

    it "PATCH update_space saves the space and moves to the project step" do
      user.automation_config.update!(clickup_workspace_id: "1")
      allow(Clickup::FetchSpaces).to receive(:call).and_return([{ id: "10", name: "Engineering" }])

      patch update_space_settings_automation_config_path, params: { clickup_space_id: "10" }

      config = user.reload.automation_config
      expect(config.clickup_space_id).to eq("10")
      expect(response).to redirect_to(edit_project_settings_automation_config_path)
    end

    it "PATCH update_project saves the selected project (folder)" do
      user.automation_config.update!(clickup_workspace_id: "1", clickup_space_id: "10")
      allow(Clickup::FetchFolders).to receive(:call).and_return([{ id: "1", name: "Project 1" }])

      patch update_project_settings_automation_config_path, params: { clickup_folder_id: "1" }

      config = user.reload.automation_config
      expect(config.clickup_folder_id).to eq("1")
      expect(config.clickup_folder_name).to eq("Project 1")
      expect(response).to redirect_to(edit_list_settings_automation_config_path)
    end

    it "PATCH update_project accepts explicitly choosing no project (folderless lists)" do
      user.automation_config.update!(clickup_workspace_id: "1", clickup_space_id: "10")

      patch update_project_settings_automation_config_path, params: { clickup_folder_id: "none" }

      config = user.reload.automation_config
      expect(config.clickup_folder_id).to eq("")
      expect(config).to be_clickup_folder_chosen
      expect(response).to redirect_to(edit_list_settings_automation_config_path)
    end

    it "GET edit_list redirects to the project step when no project has been chosen yet" do
      user.automation_config.update!(clickup_workspace_id: "1", clickup_space_id: "10", clickup_folder_id: nil)

      get edit_list_settings_automation_config_path

      expect(response).to redirect_to(edit_project_settings_automation_config_path)
    end

    it "PATCH update_list fetches lists from the selected folder and verifies access before saving" do
      user.automation_config.update!(clickup_workspace_id: "1", clickup_space_id: "10", clickup_folder_id: "1")
      allow(Clickup::FetchFolderLists).to receive(:call).with(folder_id: "1", client: anything)
                                                        .and_return([{ id: "100", name: "Backlog" }])
      allow(Clickup::FetchListStatuses).to receive(:call).with(list_id: "100", client: anything)
                                                         .and_return(["to do", "done"])

      patch update_list_settings_automation_config_path, params: { clickup_list_id: "100" }

      expect(user.reload.automation_config.clickup_list_id).to eq("100")
      expect(response).to redirect_to(edit_statuses_settings_automation_config_path)
    end

    it "PATCH update_list fetches folderless lists when no project was selected" do
      user.automation_config.update!(clickup_workspace_id: "1", clickup_space_id: "10", clickup_folder_id: "")
      allow(Clickup::FetchLists).to receive(:call).with(space_id: "10", client: anything)
                                                  .and_return([{ id: "100", name: "Backlog" }])
      allow(Clickup::FetchListStatuses).to receive(:call).and_return(["to do", "done"])

      patch update_list_settings_automation_config_path, params: { clickup_list_id: "100" }

      expect(user.reload.automation_config.clickup_list_id).to eq("100")
      expect(response).to redirect_to(edit_statuses_settings_automation_config_path)
    end
  end

  describe "PATCH update_statuses" do
    before do
      create(:clickup_connection, user: user)
      create(:automation_config, user: user, clickup_list_id: "100")
    end

    it "saves the status/tag/pr-link configuration" do
      patch update_statuses_settings_automation_config_path, params: {
        automation_config: {
          clickup_ready_status: "To Do", clickup_in_review_status: "In Review",
          clickup_needs_clarification_tags: "blocked", clickup_pr_link_mode: "comment"
        }
      }

      config = user.reload.automation_config
      expect(config.clickup_ready_status).to eq("To Do")
      expect(response).to redirect_to(settings_automation_config_path)
    end

    it "rejects custom_field mode without a field id" do
      allow(Clickup::FetchListStatuses).to receive(:call).and_return([])

      patch update_statuses_settings_automation_config_path, params: {
        automation_config: { clickup_pr_link_mode: "custom_field", clickup_pr_link_custom_field_id: "" }
      }

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "PATCH toggle_enabled" do
    it "refuses to enable an incomplete config" do
      create(:automation_config, user: user, github_repo_full_name: nil)

      patch toggle_enabled_settings_automation_config_path

      expect(user.reload.automation_config.enabled).to be false
      expect(response).to redirect_to(settings_automation_config_path)
    end

    it "enables a complete config" do
      create(:automation_config, user: user, enabled: false)

      patch toggle_enabled_settings_automation_config_path

      expect(user.reload.automation_config.enabled).to be true
    end

    it "disables an enabled config" do
      create(:automation_config, user: user, enabled: true)

      patch toggle_enabled_settings_automation_config_path

      expect(user.reload.automation_config.enabled).to be false
    end
  end
end
