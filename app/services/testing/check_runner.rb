module Testing
  # Runs the quality-check suite against the target repo. Each tool is only
  # run if ToolDetector confirms it's actually configured there — a tool
  # that isn't set up in the target repo is skipped (logged, not failed),
  # since the proposal's checklist (RuboCop/RSpec/Brakeman) is aspirational
  # per-project, not guaranteed for every target repo.
  class CheckRunner
    AVAILABLE_CHECKS = {
      "rubocop" => Testing::Checks::RubocopCheck,
      "rspec" => Testing::Checks::RspecCheck,
      "minitest" => Testing::Checks::MinitestCheck,
      "brakeman" => Testing::Checks::BrakemanCheck
    }.freeze

    def initialize(repo_path:, detector: Testing::ToolDetector.new(repo_path: repo_path))
      @repo_path = repo_path
      @detector = detector
    end

    def call
      candidate_checks.filter_map do |name, check_class|
        if check_class.configured?(@detector)
          check_class.new(repo_path: @repo_path).run
        else
          Testing::CheckResult.new(tool: name, passed: true, output: "#{name} not configured in target repo, skipped",
                                   skipped: true)
        end
      end
    end

    private

    def candidate_checks
      configured_names = ENV.fetch("QUALITY_CHECKS", "auto")

      if configured_names == "auto"
        AVAILABLE_CHECKS
      else
        names = configured_names.split(",").map(&:strip)
        AVAILABLE_CHECKS.slice(*names)
      end
    end
  end
end
