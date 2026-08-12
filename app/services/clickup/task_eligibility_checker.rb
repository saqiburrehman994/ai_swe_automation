module Clickup
  # Validates that a ready task is actually suitable for unattended
  # automation: has real description/acceptance-criteria content and isn't
  # tagged as blocked or needing clarification.
  class TaskEligibilityChecker
    MIN_DESCRIPTION_LENGTH = 20

    Result = Struct.new(:eligible?, :reason, keyword_init: true)

    def self.call(task, blocking_tags:)
      new(task, blocking_tags: blocking_tags).call
    end

    def initialize(task, blocking_tags:)
      @task = task
      @blocking_tags = blocking_tags
    end

    def call
      return Result.new(eligible?: false, reason: "description is missing or too short") if description_too_short?
      return Result.new(eligible?: false, reason: "tagged: #{blocking_tag}") if blocking_tag

      Result.new(eligible?: true, reason: nil)
    end

    private

    attr_reader :task, :blocking_tags

    def description_too_short?
      task.description.to_s.strip.length < MIN_DESCRIPTION_LENGTH
    end

    def blocking_tag
      task.tags.find { |tag| blocking_tags.include?(tag.downcase) }
    end
  end
end
