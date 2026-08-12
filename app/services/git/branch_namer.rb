module Git
  # Pure function: ClickUp task id + title -> a safe, length-capped branch name.
  class BranchNamer
    MAX_LENGTH = 60

    def self.call(task_id:, task_title:)
      slug = task_title.to_s.parameterize
      branch = "ai/#{task_id}-#{slug}"
      branch.truncate(MAX_LENGTH, omission: "")
    end
  end
end
