class AddUserToProcessedTasks < ActiveRecord::Migration[8.0]
  def change
    add_reference :processed_tasks, :user, null: true, foreign_key: true

    remove_index :processed_tasks, :clickup_task_id, unique: true
    add_index :processed_tasks, %i[clickup_task_id user_id], unique: true
  end
end
