require "rails_helper"

RSpec.describe Claude::CliInvoker do
  subject(:invoker) { described_class.new(shell_runner: shell_runner, repo_path: "/tmp/target") }

  let(:shell_runner) { double("shell_runner") }
  let(:success_status) { instance_double(Process::Status, success?: true) }

  describe "#run" do
    it "parses a successful JSON response into a Claude::Result" do
      json = { "session_id" => "abc123", "result" => "done", "is_error" => false }.to_json
      allow(shell_runner).to receive(:call).and_return([json, "", success_status])

      result = invoker.run("implement the feature")

      expect(result).to be_a(Claude::Result)
      expect(result.session_id).to eq("abc123")
      expect(result.output_text).to eq("done")
      expect(result).to be_success
    end

    it "invokes the shell runner with the expected flags and cwd" do
      json = { "session_id" => "abc123", "result" => "done", "is_error" => false }.to_json
      allow(shell_runner).to receive(:call).and_return([json, "", success_status])

      invoker.run("implement the feature")

      expect(shell_runner).to have_received(:call).with(
        "claude", "--output-format", "json", "--dangerously-skip-permissions", "-p", "implement the feature",
        chdir: "/tmp/target", timeout: anything
      )
    end

    it "raises UnrecoverableError on a non-zero exit status" do
      failed_status = instance_double(Process::Status, success?: false, exitstatus: 1)
      allow(shell_runner).to receive(:call).and_return(["", "boom", failed_status])

      expect { invoker.run("x") }.to raise_error(Orchestration::UnrecoverableError, /boom/)
    end

    it "raises UnrecoverableError when stdout is not valid JSON" do
      allow(shell_runner).to receive(:call).and_return(["not json", "", success_status])

      expect { invoker.run("x") }.to raise_error(Orchestration::UnrecoverableError, /non-JSON/)
    end
  end

  describe "#resume" do
    it "includes --resume with the given session id" do
      json = { "session_id" => "abc123", "result" => "fixed", "is_error" => false }.to_json
      allow(shell_runner).to receive(:call).and_return([json, "", success_status])

      invoker.resume("abc123", "fix the failing tests")

      expect(shell_runner).to have_received(:call).with(
        "claude", "--output-format", "json", "--dangerously-skip-permissions",
        "--resume", "abc123", "-p", "fix the failing tests",
        chdir: "/tmp/target", timeout: anything
      )
    end
  end
end
