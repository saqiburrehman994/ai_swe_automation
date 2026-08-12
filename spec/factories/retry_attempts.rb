FactoryBot.define do
  factory :retry_attempt do
    automation_run
    check_type { "rubocop" }
    attempt_number { 1 }
    passed { true }
    output { "no offenses detected" }
  end
end
