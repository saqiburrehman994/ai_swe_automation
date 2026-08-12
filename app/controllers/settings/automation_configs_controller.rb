module Settings
  class AutomationConfigsController < ApplicationController
    before_action :set_automation_config
    before_action :require_github_connection, only: %i[edit_repo update_repo edit_branch update_branch]
    before_action :require_repo_selected, only: %i[edit_branch update_branch]
    before_action :require_clickup_connection, only: %i[edit_workspace update_workspace edit_space update_space
                                                        edit_project update_project edit_list update_list
                                                        edit_statuses update_statuses]
    before_action :require_workspace_selected, only: %i[edit_space update_space]
    before_action :require_space_selected, only: %i[edit_project update_project]
    before_action :require_project_selected, only: %i[edit_list update_list]
    before_action :require_list_selected, only: %i[edit_statuses update_statuses]

    def show; end

    def edit_repo
      @query = params[:q].to_s
      @repos = github_client.repos
      @repos = @repos.select { |repo| repo.full_name.downcase.include?(@query.downcase) } if @query.present?
    rescue Orchestration::UnrecoverableError => e
      redirect_to settings_automation_config_path, alert: "Could not load GitHub repositories: #{e.message}"
    end

    def update_repo
      repo = params[:github_repo_full_name].to_s
      repository = github_client.repository(repo)

      @automation_config.update!(
        github_repo_full_name: repository.full_name, github_repo_id: repository.id,
        github_base_branch: repository.default_branch
      )
      redirect_to edit_branch_settings_automation_config_path
    rescue Orchestration::UnrecoverableError => e
      redirect_to edit_repo_settings_automation_config_path, alert: "Could not access that repository: #{e.message}"
    end

    def edit_branch
      @branches = github_client.branches(@automation_config.github_repo_full_name)
    rescue Orchestration::UnrecoverableError => e
      redirect_to settings_automation_config_path, alert: "Could not load branches: #{e.message}"
    end

    def update_branch
      @automation_config.update!(github_base_branch: params[:github_base_branch])

      if current_user.clickup_connection
        redirect_to edit_workspace_settings_automation_config_path
      else
        redirect_to settings_clickup_connection_path
      end
    end

    def edit_workspace
      @workspaces = Clickup::FetchWorkspaces.call(client: clickup_client)
    rescue Orchestration::UnrecoverableError => e
      redirect_to settings_automation_config_path, alert: "Could not load ClickUp workspaces: #{e.message}"
    end

    def update_workspace
      workspace = Clickup::FetchWorkspaces.call(client: clickup_client).find { |w| w[:id] == params[:clickup_workspace_id] }
      raise Orchestration::UnrecoverableError, "workspace not found" unless workspace

      @automation_config.update!(
        clickup_workspace_id: workspace[:id], clickup_workspace_name: workspace[:name],
        clickup_space_id: nil, clickup_space_name: nil,
        clickup_folder_id: nil, clickup_folder_name: nil, clickup_list_id: nil, clickup_list_name: nil
      )
      redirect_to edit_space_settings_automation_config_path
    rescue Orchestration::UnrecoverableError => e
      redirect_to edit_workspace_settings_automation_config_path, alert: "Could not select that workspace: #{e.message}"
    end

    def edit_space
      @spaces = Clickup::FetchSpaces.call(workspace_id: @automation_config.clickup_workspace_id, client: clickup_client)
    rescue Orchestration::UnrecoverableError => e
      redirect_to settings_automation_config_path, alert: "Could not load ClickUp spaces: #{e.message}"
    end

    def update_space
      space = Clickup::FetchSpaces.call(workspace_id: @automation_config.clickup_workspace_id, client: clickup_client)
                                  .find { |s| s[:id] == params[:clickup_space_id] }
      raise Orchestration::UnrecoverableError, "space not found" unless space

      @automation_config.update!(
        clickup_space_id: space[:id], clickup_space_name: space[:name],
        clickup_folder_id: nil, clickup_folder_name: nil, clickup_list_id: nil, clickup_list_name: nil
      )
      redirect_to edit_project_settings_automation_config_path
    rescue Orchestration::UnrecoverableError => e
      redirect_to edit_space_settings_automation_config_path, alert: "Could not select that space: #{e.message}"
    end

    def edit_project
      @folders = Clickup::FetchFolders.call(space_id: @automation_config.clickup_space_id, client: clickup_client)
    rescue Orchestration::UnrecoverableError => e
      redirect_to settings_automation_config_path, alert: "Could not load ClickUp projects: #{e.message}"
    end

    def update_project
      if params[:clickup_folder_id] == "none"
        @automation_config.update!(clickup_folder_id: "", clickup_folder_name: "No project",
                                   clickup_list_id: nil, clickup_list_name: nil)
      else
        folder = find_folder!(params[:clickup_folder_id])
        @automation_config.update!(clickup_folder_id: folder[:id], clickup_folder_name: folder[:name],
                                   clickup_list_id: nil, clickup_list_name: nil)
      end
      redirect_to edit_list_settings_automation_config_path
    rescue Orchestration::UnrecoverableError => e
      redirect_to edit_project_settings_automation_config_path, alert: "Could not select that project: #{e.message}"
    end

    def edit_list
      @lists = fetch_lists
    rescue Orchestration::UnrecoverableError => e
      redirect_to settings_automation_config_path, alert: "Could not load ClickUp lists: #{e.message}"
    end

    def update_list
      list = find_list!(params[:clickup_list_id])
      # Verifies access to the list itself (a plain GET) as well as selecting it.
      Clickup::FetchListStatuses.call(list_id: list[:id], client: clickup_client)

      @automation_config.update!(clickup_list_id: list[:id], clickup_list_name: list[:name])
      redirect_to edit_statuses_settings_automation_config_path
    rescue Orchestration::UnrecoverableError => e
      redirect_to edit_list_settings_automation_config_path, alert: "Could not select that list: #{e.message}"
    end

    def edit_statuses
      @statuses = Clickup::FetchListStatuses.call(list_id: @automation_config.clickup_list_id, client: clickup_client)
    rescue Orchestration::UnrecoverableError => e
      redirect_to settings_automation_config_path, alert: "Could not load ClickUp statuses: #{e.message}"
    end

    def update_statuses
      if @automation_config.update(statuses_params)
        redirect_to settings_automation_config_path, notice: "Automation settings saved."
      else
        @statuses = Clickup::FetchListStatuses.call(list_id: @automation_config.clickup_list_id, client: clickup_client)
        render :edit_statuses, status: :unprocessable_content
      end
    end

    def toggle_enabled
      if @automation_config.enabled?
        @automation_config.update!(enabled: false)
        redirect_to settings_automation_config_path, notice: "Automation disabled."
      elsif @automation_config.complete?
        @automation_config.update!(enabled: true)
        redirect_to settings_automation_config_path, notice: "Automation enabled."
      else
        redirect_to settings_automation_config_path,
                    alert: "Finish configuring GitHub and ClickUp before enabling automation."
      end
    end

    private

    def set_automation_config
      @automation_config = current_user.automation_config || current_user.create_automation_config!
    end

    def require_github_connection
      redirect_to settings_github_connection_path, alert: "Connect GitHub first." unless current_user.github_connection
    end

    def require_repo_selected
      return if @automation_config.github_selected?

      redirect_to edit_repo_settings_automation_config_path,
                  alert: "Select a repository first."
    end

    def require_clickup_connection
      return if current_user.clickup_connection

      redirect_to settings_clickup_connection_path,
                  alert: "Connect ClickUp first."
    end

    def require_workspace_selected
      return if @automation_config.clickup_workspace_id.present?

      redirect_to edit_workspace_settings_automation_config_path,
                  alert: "Select a workspace first."
    end

    def require_space_selected
      return if @automation_config.clickup_space_id.present?

      redirect_to edit_space_settings_automation_config_path,
                  alert: "Select a space first."
    end

    def require_project_selected
      return if @automation_config.clickup_folder_chosen?

      redirect_to edit_project_settings_automation_config_path,
                  alert: "Select a project first."
    end

    def require_list_selected
      return if @automation_config.clickup_selected?

      redirect_to edit_list_settings_automation_config_path,
                  alert: "Select a list first."
    end

    def statuses_params
      params.expect(automation_config: %i[clickup_ready_status clickup_in_review_status
                                          clickup_needs_clarification_tags clickup_pr_link_mode
                                          clickup_pr_link_custom_field_id])
    end

    def find_folder!(folder_id)
      folder = Clickup::FetchFolders.call(space_id: @automation_config.clickup_space_id, client: clickup_client)
                                    .find { |f| f[:id] == folder_id }
      raise Orchestration::UnrecoverableError, "project not found" unless folder

      folder
    end

    # clickup_folder_id is "" when the user explicitly chose "no project"
    # at the project step (see #update_project) — that means lists live
    # directly in the space (folderless), not inside any ClickUp folder.
    def fetch_lists
      if @automation_config.clickup_folder_id.present?
        Clickup::FetchFolderLists.call(folder_id: @automation_config.clickup_folder_id, client: clickup_client)
      else
        Clickup::FetchLists.call(space_id: @automation_config.clickup_space_id, client: clickup_client)
      end
    end

    def find_list!(list_id)
      list = fetch_lists.find { |l| l[:id] == list_id }
      raise Orchestration::UnrecoverableError, "list not found" unless list

      list
    end

    def github_client
      @github_client ||= Github::Client.new(token: current_user.github_connection.access_token)
    end

    def clickup_client
      @clickup_client ||= Clickup::Client.new(token: current_user.clickup_connection.access_token, auth_scheme: :oauth)
    end
  end
end
