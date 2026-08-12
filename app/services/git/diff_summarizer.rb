module Git
  # Classifies the set of changed files for the PR body — in particular,
  # flags whether the diff touches db/migrate/, since schema changes need
  # extra-careful human review before merge.
  class DiffSummarizer
    Result = Struct.new(:changed_files, :contains_migrations?, keyword_init: true)

    def self.call(changed_files)
      Result.new(
        changed_files: changed_files,
        contains_migrations?: changed_files.any? { |file| file.start_with?("db/migrate/") }
      )
    end
  end
end
