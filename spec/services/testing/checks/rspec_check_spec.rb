require "rails_helper"

RSpec.describe Testing::Checks::RspecCheck do
  subject(:check) { described_class.new(repo_path: "/tmp/target") }

  it "runs bundle exec rspec in the target repo" do
    status = instance_double(Process::Status, success?: true)
    allow(Open3).to receive(:capture3).with(Orchestration::SubprocessEnv.sanitized, "bundle", "exec", "rspec",
                                            chdir: "/tmp/target", unsetenv_others: true)
                                      .and_return(["3 examples, 0 failures", "", status])

    result = check.run

    expect(result.tool).to eq("rspec")
    expect(result).to be_passed
  end
end
