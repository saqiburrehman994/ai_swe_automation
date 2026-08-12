module Github
  class PullRequestCreator
    def self.call(branch_name:, task:, check_results:, diff_summary:, repo:, base_branch:, client:)
      new(branch_name: branch_name, task: task, check_results: check_results, diff_summary: diff_summary,
          repo: repo, base_branch: base_branch, client: client).call
    end

    def initialize(branch_name:, task:, check_results:, diff_summary:, repo:, base_branch:, client:)
      @branch_name = branch_name
      @task = task
      @check_results = check_results
      @diff_summary = diff_summary
      @repo = repo
      @base_branch = base_branch
      @client = client
    end

    def call
      body_builder = Github::PrBodyBuilder.new(task: @task, check_results: @check_results, diff_summary: @diff_summary)

      @client.create_pull_request(
        repo: @repo,
        base: @base_branch,
        head: @branch_name,
        title: body_builder.title,
        body: body_builder.call
      )
    end
  end
end
