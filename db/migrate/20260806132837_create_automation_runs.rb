class CreateAutomationRuns < ActiveRecord::Migration[8.0]
  def change
    create_table :automation_runs do |t|
      t.string :clickup_task_id, null: false
      t.string :clickup_task_name
      t.string :branch_name
      t.integer :status, null: false, default: 0
      t.string :pr_url
      t.integer :pr_number
      t.string :claude_session_id
      t.integer :retry_count, null: false, default: 0
      t.text :error_message
      t.datetime :started_at
      t.datetime :finished_at

      t.timestamps
    end

    add_index :automation_runs, :clickup_task_id
    add_index :automation_runs, :status
  end
end
