class CreateProcessedTasks < ActiveRecord::Migration[8.0]
  def change
    create_table :processed_tasks do |t|
      t.string :clickup_task_id, null: false
      t.integer :status, null: false, default: 0
      t.references :automation_run, null: true, foreign_key: true

      t.timestamps
    end

    add_index :processed_tasks, :clickup_task_id, unique: true
  end
end
