require "rails_helper"

RSpec.describe Orchestration::Retryable do
  it "returns the block's value when it succeeds on the first attempt" do
    result = described_class.with_retries { "ok" }
    expect(result).to eq("ok")
  end

  it "retries on RecoverableError up to max_attempts, then raises" do
    attempts = 0

    expect do
      described_class.with_retries(max_attempts: 3) do
        attempts += 1
        raise Orchestration::RecoverableError, "boom"
      end
    end.to raise_error(Orchestration::RecoverableError)

    expect(attempts).to eq(3)
  end

  it "succeeds if a later attempt does not raise" do
    attempts = 0

    result = described_class.with_retries(max_attempts: 3) do
      attempts += 1
      raise Orchestration::RecoverableError, "boom" if attempts < 2

      "ok"
    end

    expect(result).to eq("ok")
    expect(attempts).to eq(2)
  end

  it "does not retry UnrecoverableError" do
    attempts = 0

    expect do
      described_class.with_retries(max_attempts: 3) do
        attempts += 1
        raise Orchestration::UnrecoverableError, "boom"
      end
    end.to raise_error(Orchestration::UnrecoverableError)

    expect(attempts).to eq(1)
  end
end
