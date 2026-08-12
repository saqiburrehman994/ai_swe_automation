# Temporarily sets ENV vars for the duration of a block, restoring previous
# values (including absence) afterwards. Used by specs for services that
# read configuration directly from ENV.
module EnvHelper
  def with_env(vars)
    originals = vars.each_with_object({}) { |(key, _), memo| memo[key] = ENV[key.to_s] }
    vars.each { |key, value| ENV[key.to_s] = value }
    yield
  ensure
    originals.each { |key, value| ENV[key.to_s] = value }
  end
end

RSpec.configure { |config| config.include EnvHelper }
