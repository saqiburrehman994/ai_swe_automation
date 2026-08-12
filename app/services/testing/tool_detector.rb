require "bundler"

module Testing
  # Inspects the TARGET repo's own Gemfile.lock to determine which quality
  # tools are actually configured there. Never assumes a tool is present —
  # different target repos have different setups (e.g. the first real target
  # repo uses Minitest, not RSpec, and has neither RuboCop nor Brakeman).
  class ToolDetector
    def initialize(repo_path:)
      @repo_path = Pathname.new(repo_path)
    end

    def gem_present?(gem_name)
      lockfile_specs.any? { |spec| spec.name == gem_name }
    end

    def rubocop_configured?
      lockfile_specs.any? { |spec| spec.name.start_with?("rubocop") }
    end

    def rspec_configured?
      gem_present?("rspec-rails") && @repo_path.join("spec/spec_helper.rb").exist?
    end

    def minitest_configured?
      @repo_path.join("test/test_helper.rb").exist?
    end

    def brakeman_configured?
      gem_present?("brakeman")
    end

    private

    def lockfile_specs
      @lockfile_specs ||= parse_lockfile
    end

    def parse_lockfile
      lockfile = @repo_path.join("Gemfile.lock")
      return [] unless lockfile.exist?

      Bundler::LockfileParser.new(lockfile.read).specs
    end
  end
end
