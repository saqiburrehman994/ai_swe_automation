class CreateRetryAttempts < ActiveRecord::Migration[8.0]
  def change
    create_table :retry_attempts do |t|
      t.references :automation_run, null: false, foreign_key: true
      t.string :check_type, null: false
      t.integer :attempt_number, null: false
      t.boolean :passed, null: false, default: false
      t.text :output

      t.timestamps
    end

    add_index :retry_attempts, %i[automation_run_id check_type attempt_number],
              unique: true, name: "index_retry_attempts_on_run_check_attempt"
  end
end
