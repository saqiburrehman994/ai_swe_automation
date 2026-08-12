class CreateExecutionLogs < ActiveRecord::Migration[8.0]
  def change
    create_table :execution_logs do |t|
      t.references :automation_run, null: false, foreign_key: true
      t.string :step, null: false
      t.integer :level, null: false, default: 1
      t.text :message
      t.jsonb :metadata, null: false, default: {}
      t.datetime :occurred_at, null: false

      t.timestamps
    end

    add_index :execution_logs, %i[automation_run_id occurred_at]
    add_index :execution_logs, :level
  end
end
