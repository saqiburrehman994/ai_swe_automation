require "open3"

module Testing
  module Checks
    class MinitestCheck
      TOOL = "minitest".freeze

      def self.configured?(detector)
        detector.minitest_configured?
      end

      def initialize(repo_path:)
        @repo_path = repo_path
      end

      def run
        command = if File.exist?(File.join(@repo_path,
                                           "bin/rails"))
                    ["bin/rails", "test"]
                  else
                    %w[bundle exec rails test]
                  end
        stdout, stderr, status = Open3.capture3(Orchestration::SubprocessEnv.sanitized, *command,
                                                chdir: @repo_path, unsetenv_others: true)
        Testing::CheckResult.new(tool: TOOL, passed: status.success?, output: stdout + stderr, skipped: false)
      end
    end
  end
end
