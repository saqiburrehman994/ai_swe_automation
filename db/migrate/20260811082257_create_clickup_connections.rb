class CreateClickupConnections < ActiveRecord::Migration[8.0]
  def change
    create_table :clickup_connections do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.text :access_token, null: false
      t.string :clickup_user_id
      t.string :clickup_username
      t.string :status, null: false, default: "active"

      t.timestamps
    end
  end
end
