require "open3"
require "timeout"

module Claude
  # Shells out to the `claude` CLI in headless/print mode. Runs with
  # permission prompts bypassed since this executes unattended, and with cwd
  # set to the caller's repo_path (the user's cloned workspace — see
  # Git::WorkspaceManager) so Claude edits/tests/git-operates on the target
  # repo, never this app's own code.
  #
  # The shell runner is injectable so specs never actually spawn a process.
  class CliInvoker
    def initialize(repo_path:, shell_runner: method(:default_shell_runner))
      @shell_runner = shell_runner
      @repo_path = repo_path
    end

    def run(prompt)
      invoke(base_args + ["-p", prompt])
    end

    def resume(session_id, prompt)
      invoke(base_args + ["--resume", session_id, "-p", prompt])
    end

    private

    def base_args
      [cli_path, "--output-format", "json", "--dangerously-skip-permissions"]
    end

    def invoke(args)
      Orchestration::Retryable.with_retries(max_attempts: 2) do
        stdout, stderr, status = @shell_runner.call(*args, chdir: @repo_path, timeout: timeout_seconds)

        unless status.success?
          raise Orchestration::UnrecoverableError, "claude CLI exited #{status.exitstatus}: #{stderr}"
        end

        parse(stdout)
      end
    end

    def parse(stdout)
      json = JSON.parse(stdout)
      Claude::Result.new(
        session_id: json["session_id"],
        output_text: json["result"],
        success: json["is_error"] != true,
        raw: json
      )
    rescue JSON::ParserError => e
      raise Orchestration::UnrecoverableError, "claude CLI returned non-JSON output: #{e.message}"
    end

    def default_shell_runner(*command, chdir:, timeout:)
      stdout = +""
      stderr = +""
      status = nil

      env = Orchestration::SubprocessEnv.sanitized
      Open3.popen3(env, *command, chdir: chdir, unsetenv_others: true) do |stdin, stdout_io, stderr_io, wait_thread|
        stdin.close
        read_with_timeout(timeout, wait_thread) do
          stdout << stdout_io.read
          stderr << stderr_io.read
          status = wait_thread.value
        end
      end

      [stdout, stderr, status]
    end

    def read_with_timeout(timeout, wait_thread, &)
      Timeout.timeout(timeout, &)
    rescue Timeout::Error
      begin
        Process.kill("TERM", wait_thread.pid)
      rescue StandardError
        nil
      end
      raise Orchestration::RecoverableError, "claude CLI timed out after #{timeout}s"
    end

    def cli_path
      ENV.fetch("CLAUDE_CLI_PATH", "claude")
    end

    def timeout_seconds
      ENV.fetch("CLAUDE_CLI_TIMEOUT_SECONDS", 1800).to_i
    end
  end
end
