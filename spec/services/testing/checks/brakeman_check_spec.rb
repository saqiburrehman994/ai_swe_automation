require "rails_helper"

RSpec.describe Testing::Checks::BrakemanCheck do
  subject(:check) { described_class.new(repo_path: "/tmp/target") }

  it "runs bundle exec brakeman in the target repo" do
    status = instance_double(Process::Status, success?: true)
    allow(Open3).to receive(:capture3).with(Orchestration::SubprocessEnv.sanitized, "bundle", "exec", "brakeman",
                                            "-q", "--no-pager", chdir: "/tmp/target", unsetenv_others: true)
                                      .and_return(["No warnings found", "", status])

    result = check.run

    expect(result.tool).to eq("brakeman")
    expect(result).to be_passed
  end
end
