FactoryBot.define do
  factory :processed_task do
    sequence(:clickup_task_id) { |n| "task_#{n}" }
    status { :picked }
  end
end
