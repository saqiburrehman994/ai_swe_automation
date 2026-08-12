# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2026_08_11_104134) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "automation_configs", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "github_repo_full_name"
    t.bigint "github_repo_id"
    t.string "github_base_branch", default: "main"
    t.string "clickup_workspace_id"
    t.string "clickup_workspace_name"
    t.string "clickup_space_id"
    t.string "clickup_space_name"
    t.string "clickup_list_id"
    t.string "clickup_list_name"
    t.string "clickup_ready_status", default: "Ready"
    t.string "clickup_in_review_status", default: "In Review"
    t.string "clickup_needs_clarification_tags", default: "needs clarification,blocked"
    t.string "clickup_pr_link_mode", default: "comment", null: false
    t.string "clickup_pr_link_custom_field_id"
    t.boolean "enabled", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "clickup_folder_id"
    t.string "clickup_folder_name"
    t.index ["user_id"], name: "index_automation_configs_on_user_id", unique: true
  end

  create_table "automation_runs", force: :cascade do |t|
    t.string "clickup_task_id", null: false
    t.string "clickup_task_name"
    t.string "branch_name"
    t.integer "status", default: 0, null: false
    t.string "pr_url"
    t.integer "pr_number"
    t.string "claude_session_id"
    t.integer "retry_count", default: 0, null: false
    t.text "error_message"
    t.datetime "started_at"
    t.datetime "finished_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id"
    t.index ["clickup_task_id"], name: "index_automation_runs_on_clickup_task_id"
    t.index ["status"], name: "index_automation_runs_on_status"
    t.index ["user_id"], name: "index_automation_runs_on_user_id"
  end

  create_table "clickup_connections", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.text "access_token", null: false
    t.string "clickup_user_id"
    t.string "clickup_username"
    t.string "status", default: "active", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_clickup_connections_on_user_id", unique: true
  end

  create_table "execution_logs", force: :cascade do |t|
    t.bigint "automation_run_id", null: false
    t.string "step", null: false
    t.integer "level", default: 1, null: false
    t.text "message"
    t.jsonb "metadata", default: {}, null: false
    t.datetime "occurred_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["automation_run_id", "occurred_at"], name: "index_execution_logs_on_automation_run_id_and_occurred_at"
    t.index ["automation_run_id"], name: "index_execution_logs_on_automation_run_id"
    t.index ["level"], name: "index_execution_logs_on_level"
  end

  create_table "github_connections", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.text "access_token", null: false
    t.text "refresh_token"
    t.datetime "token_expires_at"
    t.string "github_login", null: false
    t.bigint "github_user_id", null: false
    t.string "status", default: "active", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_github_connections_on_user_id", unique: true
  end

  create_table "processed_tasks", force: :cascade do |t|
    t.string "clickup_task_id", null: false
    t.integer "status", default: 0, null: false
    t.bigint "automation_run_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id"
    t.index ["automation_run_id"], name: "index_processed_tasks_on_automation_run_id"
    t.index ["clickup_task_id", "user_id"], name: "index_processed_tasks_on_clickup_task_id_and_user_id", unique: true
    t.index ["user_id"], name: "index_processed_tasks_on_user_id"
  end

  create_table "retry_attempts", force: :cascade do |t|
    t.bigint "automation_run_id", null: false
    t.string "check_type", null: false
    t.integer "attempt_number", null: false
    t.boolean "passed", default: false, null: false
    t.text "output"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["automation_run_id", "check_type", "attempt_number"], name: "index_retry_attempts_on_run_check_attempt", unique: true
    t.index ["automation_run_id"], name: "index_retry_attempts_on_automation_run_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", null: false
    t.string "password_digest", null: false
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "automation_configs", "users"
  add_foreign_key "automation_runs", "users"
  add_foreign_key "clickup_connections", "users"
  add_foreign_key "execution_logs", "automation_runs"
  add_foreign_key "github_connections", "users"
  add_foreign_key "processed_tasks", "automation_runs"
  add_foreign_key "processed_tasks", "users"
  add_foreign_key "retry_attempts", "automation_runs"
end
