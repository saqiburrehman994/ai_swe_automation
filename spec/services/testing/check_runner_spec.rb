require "rails_helper"

RSpec.describe Testing::CheckRunner do
  subject(:runner) { described_class.new(repo_path: "/tmp/target", detector: detector) }

  let(:detector) { instance_double(Testing::ToolDetector) }

  before do
    allow(detector).to receive_messages(rspec_configured?: false, minitest_configured?: true,
                                        brakeman_configured?: false)

    fake_minitest_check = instance_double(Testing::Checks::MinitestCheck)
    allow(Testing::Checks::MinitestCheck).to receive(:new)
      .with(repo_path: "/tmp/target").and_return(fake_minitest_check)
    allow(fake_minitest_check).to receive(:run).and_return(
      Testing::CheckResult.new(tool: "minitest", passed: true, output: "", skipped: false)
    )
  end

  it "skips tools that aren't configured in the target repo, without failing the run" do
    allow(detector).to receive(:rubocop_configured?).and_return(false)

    results = with_env("QUALITY_CHECKS" => "auto") { runner.call }

    rubocop_result = results.find { |r| r.tool == "rubocop" }
    expect(rubocop_result).to be_skipped
    expect(rubocop_result).to be_passed
  end

  it "runs a configured tool and records its actual result" do
    allow(detector).to receive(:rubocop_configured?).and_return(true)
    fake_check = instance_double(Testing::Checks::RubocopCheck)
    allow(Testing::Checks::RubocopCheck).to receive(:new).with(repo_path: "/tmp/target").and_return(fake_check)
    allow(fake_check).to receive(:run).and_return(
      Testing::CheckResult.new(tool: "rubocop", passed: false, output: "1 offense", skipped: false)
    )

    results = with_env("QUALITY_CHECKS" => "auto") { runner.call }

    rubocop_result = results.find { |r| r.tool == "rubocop" }
    expect(rubocop_result).not_to be_passed
    expect(rubocop_result).not_to be_skipped
  end

  it "narrows candidates to an explicit QUALITY_CHECKS list" do
    allow(detector).to receive(:rubocop_configured?).and_return(true)

    results = with_env("QUALITY_CHECKS" => "minitest") { runner.call }

    expect(results.map(&:tool)).to eq(["minitest"])
  end
end
