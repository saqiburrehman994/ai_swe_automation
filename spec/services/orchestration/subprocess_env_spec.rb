require "rails_helper"

RSpec.describe Orchestration::SubprocessEnv do
  describe ".sanitized" do
    it "only includes the allowlisted keys, dropping app-specific config like DATABASE_URL" do
      with_env("DATABASE_URL" => "postgres://evil/db", "REDIS_URL" => "redis://evil",
               "RAILS_MASTER_KEY" => "secret", "PATH" => "/usr/bin") do
        sanitized = described_class.sanitized

        expect(sanitized["PATH"]).to eq("/usr/bin")
        expect(sanitized.keys).to all(be_in(Orchestration::SubprocessEnv::ALLOWED_KEYS))
        expect(sanitized).not_to have_key("DATABASE_URL")
        expect(sanitized).not_to have_key("REDIS_URL")
        expect(sanitized).not_to have_key("RAILS_MASTER_KEY")
      end
    end

    it "drops keys that are present in ENV but not in the allowlist" do
      with_env("SOME_RANDOM_APP_SECRET" => "value") do
        expect(described_class.sanitized).not_to have_key("SOME_RANDOM_APP_SECRET")
      end
    end
  end
end
