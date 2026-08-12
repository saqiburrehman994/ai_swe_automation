require "rails_helper"

RSpec.describe Testing::Checks::MinitestCheck do
  subject(:check) { described_class.new(repo_path: "/tmp/target") }

  it "runs bin/rails test when a bin/rails binstub exists" do
    allow(File).to receive(:exist?).with("/tmp/target/bin/rails").and_return(true)
    status = instance_double(Process::Status, success?: true)
    allow(Open3).to receive(:capture3).with(Orchestration::SubprocessEnv.sanitized, "bin/rails", "test",
                                            chdir: "/tmp/target", unsetenv_others: true)
                                      .and_return(["5 runs, 0 failures", "", status])

    result = check.run

    expect(result.tool).to eq("minitest")
    expect(result).to be_passed
  end

  it "falls back to bundle exec rails test when there is no binstub" do
    allow(File).to receive(:exist?).with("/tmp/target/bin/rails").and_return(false)
    status = instance_double(Process::Status, success?: true)
    allow(Open3).to receive(:capture3).with(Orchestration::SubprocessEnv.sanitized, "bundle", "exec", "rails", "test",
                                            chdir: "/tmp/target", unsetenv_others: true)
                                      .and_return(["5 runs, 0 failures", "", status])

    result = check.run

    expect(result).to be_passed
  end
end
