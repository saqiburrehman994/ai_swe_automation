FactoryBot.define do
  factory :execution_log do
    automation_run
    step { "run_started" }
    level { :info }
    message { "started" }
    occurred_at { Time.current }
  end
end
