FactoryBot.define do
  factory :automation_run do
    sequence(:clickup_task_id) { |n| "task_#{n}" }
    clickup_task_name { "Fix the login bug" }
    status { :pending }
    started_at { Time.current }
  end
end
