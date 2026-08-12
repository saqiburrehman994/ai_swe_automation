require "rails_helper"

RSpec.describe Testing::ToolDetector do
  let(:fixtures_root) { Rails.root.join("spec/support/fixtures/target_repos") }

  context "against a repo shaped like erisa's actual lockfile (Minitest only, no RuboCop/Brakeman)" do
    subject(:detector) { described_class.new(repo_path: fixtures_root.join("minitest_only")) }

    it "detects Minitest as configured" do
      expect(detector.minitest_configured?).to be true
    end

    it "does not detect RuboCop, RSpec, or Brakeman as configured" do
      expect(detector.rubocop_configured?).to be false
      expect(detector.rspec_configured?).to be false
      expect(detector.brakeman_configured?).to be false
    end
  end

  context "against a repo with RuboCop, RSpec, and Brakeman configured" do
    subject(:detector) { described_class.new(repo_path: fixtures_root.join("with_rubocop_and_rspec")) }

    it "detects all three as configured" do
      expect(detector.rubocop_configured?).to be true
      expect(detector.rspec_configured?).to be true
      expect(detector.brakeman_configured?).to be true
    end
  end

  context "when the target repo has no Gemfile.lock" do
    subject(:detector) { described_class.new(repo_path: Dir.mktmpdir) }

    it "treats every tool as not configured rather than raising" do
      expect(detector.rubocop_configured?).to be false
      expect(detector.brakeman_configured?).to be false
    end
  end
end
