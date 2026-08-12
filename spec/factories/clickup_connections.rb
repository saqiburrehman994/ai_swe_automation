FactoryBot.define do
  factory :clickup_connection do
    user
    access_token { "cu_test_token" }
    sequence(:clickup_user_id, &:to_s)
    sequence(:clickup_username) { |n| "clickupuser#{n}" }
    status { "active" }
  end
end
