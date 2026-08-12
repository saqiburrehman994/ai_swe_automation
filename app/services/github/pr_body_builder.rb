module Github
  # Builds the PR title/body from the ClickUp task, the quality-check
  # results, and the diff summary — including an explicit callout when the
  # diff touches db/migrate/, since schema changes need careful human review.
  class PrBodyBuilder
    def self.call(task:, check_results:, diff_summary:)
      new(task: task, check_results: check_results, diff_summary: diff_summary).call
    end

    def initialize(task:, check_results:, diff_summary:)
      @task = task
      @check_results = check_results
      @diff_summary = diff_summary
    end

    def title
      "[#{@task.id}] #{@task.name}"
    end

    def call
      <<~BODY
        #{migration_warning}## Task
        #{@task.url}

        #{@task.description}

        ## Quality checks
        #{checks_summary}

        ## Changed files
        #{changed_files_summary}

        ---
        Generated automatically by ai_swe_automation. This PR was never merged
        automatically — it is waiting for human review.
      BODY
    end

    private

    def migration_warning
      return "" unless @diff_summary.contains_migrations?

      "> **⚠️ Contains database migrations — review carefully before merging.**\n\n"
    end

    def checks_summary
      @check_results.map do |result|
        icon = if result.skipped?
                 "⏭️"
               else
                 (result.passed? ? "✅" : "❌")
               end
        status = if result.skipped?
                   "skipped"
                 else
                   (result.passed? ? "passed" : "failed")
                 end
        "- #{icon} #{result.tool}: #{status}"
      end.join("\n")
    end

    def changed_files_summary
      @diff_summary.changed_files.map { |file| "- #{file}" }.join("\n")
    end
  end
end
