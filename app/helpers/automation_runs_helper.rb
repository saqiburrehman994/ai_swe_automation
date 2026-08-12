module AutomationRunsHelper
  # pr_url is always set by our own PullRequestCreator from GitHub's API
  # response, but it's still a stored string rendered into an href — only
  # allow http(s) so it can never become a javascript:/data: URI.
  def safe_pr_url(automation_run)
    url = automation_run.pr_url
    url if url.present? && url.match?(%r{\Ahttps?://})
  end
end
