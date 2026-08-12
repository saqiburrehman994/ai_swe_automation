class CreateGithubConnections < ActiveRecord::Migration[8.0]
  def change
    create_table :github_connections do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.text :access_token, null: false
      t.text :refresh_token
      t.datetime :token_expires_at
      t.string :github_login, null: false
      t.bigint :github_user_id, null: false
      t.string :status, null: false, default: "active"

      t.timestamps
    end
  end
end
