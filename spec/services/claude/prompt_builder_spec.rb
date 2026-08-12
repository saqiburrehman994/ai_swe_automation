require "rails_helper"

RSpec.describe Claude::PromptBuilder do
  describe ".initial_prompt" do
    it "includes the task title, description, and comments" do
      task = Clickup::Task.new(raw: {
                                 "id" => "1", "name" => "Fix login bug", "text_content" => "Users cannot log in.",
                                 "comments" => [{ "comment_text" => "Happens only on Safari" }]
                               })

      prompt = described_class.initial_prompt(task)

      expect(prompt).to include("Fix login bug")
      expect(prompt).to include("Users cannot log in.")
      expect(prompt).to include("Happens only on Safari")
    end
  end

  describe ".fix_prompt" do
    it "includes each failing check's tool name and output" do
      failed = [
        Testing::CheckResult.new(tool: "rubocop", passed: false, output: "Layout/TrailingWhitespace", skipped: false)
      ]

      prompt = described_class.fix_prompt(failed)

      expect(prompt).to include("rubocop")
      expect(prompt).to include("Layout/TrailingWhitespace")
    end
  end
end
