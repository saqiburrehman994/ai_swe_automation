require "rails_helper"

RSpec.describe Testing::Checks::RubocopCheck do
  subject(:check) { described_class.new(repo_path: "/tmp/target") }

  it "runs bundle exec rubocop in the target repo and reports success" do
    status = instance_double(Process::Status, success?: true)
    allow(Open3).to receive(:capture3).with(Orchestration::SubprocessEnv.sanitized, "bundle", "exec", "rubocop",
                                            chdir: "/tmp/target", unsetenv_others: true)
                                      .and_return(["no offenses", "", status])

    result = check.run

    expect(result.tool).to eq("rubocop")
    expect(result).to be_passed
    expect(result).not_to be_skipped
    expect(result.output).to include("no offenses")
  end

  it "reports failure with the combined output when rubocop finds offenses" do
    status = instance_double(Process::Status, success?: false)
    allow(Open3).to receive(:capture3).and_return(["1 offense detected", "", status])

    result = check.run

    expect(result).not_to be_passed
    expect(result.output).to include("1 offense detected")
  end
end
