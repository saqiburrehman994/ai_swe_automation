module Orchestration
  # Subprocesses that run inside a cloned target repo (git, the claude CLI,
  # and the target repo's own quality-check tools) must never inherit this
  # app's own environment — its DATABASE_URL/REDIS_URL, OAuth secrets, or
  # Bundler context (an inherited BUNDLE_GEMFILE would point at *this*
  # app's Gemfile instead of the target repo's own). This is not
  # theoretical: a target repo's own `bundle exec rspec` once inherited
  # DATABASE_URL and loaded that repo's schema over this app's database.
  #
  # Callers pass `Orchestration::SubprocessEnv.sanitized` as the leading
  # env hash to Open3/Process.spawn together with `unsetenv_others: true`,
  # which clears the entire environment before spawning and lets through
  # only the keys below.
  module SubprocessEnv
    ALLOWED_KEYS = %w[PATH HOME USER LOGNAME LANG LC_ALL TERM TMPDIR].freeze

    def self.sanitized
      ENV.to_h.slice(*ALLOWED_KEYS)
    end
  end
end
