# Skip real sleeps in Orchestration::Retryable during specs so tests
# exercising retry/backoff paths stay fast.
RSpec.configure do |config|
  config.before do
    allow(Orchestration::Retryable).to receive(:sleep)
  end
end
