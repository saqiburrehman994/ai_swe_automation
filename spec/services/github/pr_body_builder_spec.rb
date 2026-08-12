require "rails_helper"

RSpec.describe Github::PrBodyBuilder do
  let(:task) { Clickup::Task.new(raw: { "id" => "1", "name" => "Fix bug", "text_content" => "desc", "url" => "https://clickup.com/t/1" }) }
  let(:check_results) do
    [
      Testing::CheckResult.new(tool: "rubocop", passed: true, output: "", skipped: false),
      Testing::CheckResult.new(tool: "brakeman", passed: true, output: "", skipped: true)
    ]
  end

  it "builds a title from the task id and name" do
    builder = described_class.new(task: task, check_results: check_results, diff_summary: Git::DiffSummarizer.call([]))
    expect(builder.title).to eq("[1] Fix bug")
  end

  it "includes a migration warning when the diff contains db/migrate files" do
    diff_summary = Git::DiffSummarizer.call(["db/migrate/20260101_add_foo.rb"])
    body = described_class.call(task: task, check_results: check_results, diff_summary: diff_summary)

    expect(body).to include("Contains database migrations")
  end

  it "omits the migration warning when there are no migrations" do
    diff_summary = Git::DiffSummarizer.call(["app/models/user.rb"])
    body = described_class.call(task: task, check_results: check_results, diff_summary: diff_summary)

    expect(body).not_to include("Contains database migrations")
  end

  it "summarizes check results, distinguishing passed from skipped" do
    diff_summary = Git::DiffSummarizer.call([])
    body = described_class.call(task: task, check_results: check_results, diff_summary: diff_summary)

    expect(body).to include("rubocop: passed")
    expect(body).to include("brakeman: skipped")
  end
end
