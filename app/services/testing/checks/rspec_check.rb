require "open3"

module Testing
  module Checks
    class RspecCheck
      TOOL = "rspec".freeze

      def self.configured?(detector)
        detector.rspec_configured?
      end

      def initialize(repo_path:)
        @repo_path = repo_path
      end

      def run
        stdout, stderr, status = Open3.capture3(Orchestration::SubprocessEnv.sanitized, "bundle", "exec", "rspec",
                                                chdir: @repo_path, unsetenv_others: true)
        Testing::CheckResult.new(tool: TOOL, passed: status.success?, output: stdout + stderr, skipped: false)
      end
    end
  end
end
