require "rails_helper"

RSpec.describe Github::PullRequestCreator do
  let(:client) { instance_double(Github::Client) }
  let(:task) { Clickup::Task.new(raw: { "id" => "1", "name" => "Fix bug", "text_content" => "desc", "url" => "https://clickup.com/t/1" }) }
  let(:diff_summary) { Git::DiffSummarizer.call(["app/models/user.rb"]) }

  it "creates a PR against the given repo/base branch using the built title/body" do
    expect(client).to receive(:create_pull_request).with(
      repo: "org/repo", base: "main", head: "ai/1-fix-bug",
      title: "[1] Fix bug", body: a_string_including("app/models/user.rb")
    )

    described_class.call(
      branch_name: "ai/1-fix-bug", task: task, check_results: [], diff_summary: diff_summary,
      repo: "org/repo", base_branch: "main", client: client
    )
  end
end
