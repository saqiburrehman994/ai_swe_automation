source "https://rubygems.org"

gem "rails", "~> 8.0.2"
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem "propshaft"
# Use postgresql as the database for Active Record
gem "pg", "~> 1.5"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 6.4"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[windows jruby]

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Add HTTP asset caching/compression and X-Sendfile acceleration to Puma [https://github.com/basecamp/thruster/]
gem "thruster", require: false

# Background jobs + scheduling
gem "connection_pool", "< 3.0"
gem "redis", "~> 5.3"
gem "sidekiq", "~> 7.3"
gem "sidekiq-cron", "~> 2.0"

# External API clients
gem "httparty", "~> 0.22"
gem "octokit", "~> 10.0"

# Authentication
gem "bcrypt", "~> 3.1.20"

# Env-based configuration
gem "dotenv-rails", "~> 3.1", groups: %i[development test]

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[mri windows], require: "debug/prelude"

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", "~> 6.2", require: false

  gem "rubocop", "~> 1.69", require: false
  gem "rubocop-rails", "~> 2.27", require: false
  gem "rubocop-rspec", "~> 3.3", require: false

  gem "factory_bot_rails", "~> 6.4"
  gem "rspec-rails", "~> 7.1"
  gem "shoulda-matchers", "~> 6.4"
  gem "webmock", "~> 3.24"
end
