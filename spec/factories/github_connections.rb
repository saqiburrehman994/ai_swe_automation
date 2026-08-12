FactoryBot.define do
  factory :github_connection do
    user
    access_token { "gho_test_token" }
    sequence(:github_login) { |n| "octouser#{n}" }
    sequence(:github_user_id) { |n| n }
    status { "active" }
  end
end
