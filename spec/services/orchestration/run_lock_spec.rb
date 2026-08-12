require "rails_helper"

RSpec.describe Orchestration::RunLock do
  let(:test_redis_url) { "redis://localhost:6379/15" }

  around do |example|
    with_env("REDIS_URL" => test_redis_url) do
      described_class.instance_variable_set(:@redis, nil)
      example.run
      described_class.redis.flushdb
      described_class.instance_variable_set(:@redis, nil)
    end
  end

  it "yields when the lock is available" do
    ran = false
    described_class.with_lock { ran = true }
    expect(ran).to be true
  end

  it "releases the lock after the block completes" do
    described_class.with_lock { :noop }
    expect(described_class.redis.get(described_class::LOCK_KEY)).to be_nil
  end

  it "raises LockUnavailableError when a lock is already held" do
    described_class.redis.set(described_class::LOCK_KEY, "someone-else", nx: true, ex: 60)

    expect { described_class.with_lock { :noop } }.to raise_error(Orchestration::LockUnavailableError)
  end

  it "releases the lock even if the block raises" do
    expect do
      described_class.with_lock { raise "boom" }
    end.to raise_error("boom")

    expect(described_class.redis.get(described_class::LOCK_KEY)).to be_nil
  end

  it "scopes the lock to the given key, so different keys don't block each other" do
    described_class.redis.set("user:1:lock", "held", nx: true, ex: 60)

    ran = false
    described_class.with_lock(lock_key: "user:2:lock") { ran = true }

    expect(ran).to be true
    described_class.redis.del("user:1:lock")
  end

  it "raises when the same custom key is already held" do
    described_class.redis.set("user:1:lock", "held", nx: true, ex: 60)

    expect do
      described_class.with_lock(lock_key: "user:1:lock") { :noop }
    end.to raise_error(Orchestration::LockUnavailableError)

    described_class.redis.del("user:1:lock")
  end
end
