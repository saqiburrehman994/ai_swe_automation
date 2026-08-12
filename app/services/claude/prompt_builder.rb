module Claude
  # Builds the initial implementation prompt from a ClickUp task, and the
  # follow-up fix prompt from failing quality-check output.
  class PromptBuilder
    def self.initial_prompt(task)
      new.initial_prompt(task)
    end

    def self.fix_prompt(failed_results)
      new.fix_prompt(failed_results)
    end

    def initial_prompt(task)
      comments = task.comments.map { |c| c["comment_text"] || c.dig("comment", 0, "text") }.compact

      <<~PROMPT
        You are implementing the following development task. Follow the existing
        coding style and conventions in this repository.

        Task: #{task.name}

        Description / acceptance criteria:
        #{task.description}

        #{"Comments:\n#{comments.map { |c| "- #{c}" }.join("\n")}" if comments.any?}

        Implement the requested feature or bug fix, including tests where the
        project's testing conventions call for them. Do not merge or push
        anything yourself.
      PROMPT
    end

    def fix_prompt(failed_results)
      details = failed_results.map { |r| "### #{r.tool}\n#{r.output}" }.join("\n\n")

      <<~PROMPT
        The following quality checks failed after your last change. Analyze the
        failures below, fix the underlying issues, and do not introduce
        regressions elsewhere.

        #{details}
      PROMPT
    end
  end
end
