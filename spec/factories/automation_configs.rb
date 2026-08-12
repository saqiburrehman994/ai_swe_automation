FactoryBot.define do
  factory :automation_config do
    user
    github_repo_full_name { "org/repo" }
    github_repo_id { 1 }
    github_base_branch { "main" }
    clickup_workspace_id { "team_1" }
    clickup_workspace_name { "Acme" }
    clickup_space_id { "space_1" }
    clickup_space_name { "Engineering" }
    clickup_folder_id { "folder_1" }
    clickup_folder_name { "Project 1" }
    clickup_list_id { "list_1" }
    clickup_list_name { "Backlog" }
    clickup_ready_status { "Ready" }
    clickup_in_review_status { "In Review" }
    clickup_needs_clarification_tags { "needs clarification,blocked" }
    clickup_pr_link_mode { "comment" }
    enabled { true }
  end
end
