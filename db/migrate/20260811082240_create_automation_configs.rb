class CreateAutomationConfigs < ActiveRecord::Migration[8.0]
  def change
    create_table :automation_configs do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.string :github_repo_full_name
      t.bigint :github_repo_id
      t.string :github_base_branch, default: "main"
      t.string :clickup_workspace_id
      t.string :clickup_workspace_name
      t.string :clickup_space_id
      t.string :clickup_space_name
      t.string :clickup_list_id
      t.string :clickup_list_name
      t.string :clickup_ready_status, default: "Ready"
      t.string :clickup_in_review_status, default: "In Review"
      t.string :clickup_needs_clarification_tags, default: "needs clarification,blocked"
      t.string :clickup_pr_link_mode, null: false, default: "comment"
      t.string :clickup_pr_link_custom_field_id
      t.boolean :enabled, null: false, default: false

      t.timestamps
    end
  end
end
