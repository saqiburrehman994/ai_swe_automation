module Github
  # Thin wrapper around Octokit so callers don't reach for the gem directly
  # and to keep auth/config in one place.
  class Client
    def initialize(token:)
      @octokit = Octokit::Client.new(access_token: token)
    end

    def user
      with_error_handling { @octokit.user }
    end

    # Repos the token's user has access to, most recently pushed first —
    # both the listing and the selection UI's proof of access.
    def repos
      with_error_handling { @octokit.repos(nil, sort: "pushed") }
    end

    def branches(repo)
      with_error_handling { @octokit.branches(repo) }
    end

    def repository(repo)
      with_error_handling { @octokit.repository(repo) }
    end

    def create_pull_request(repo:, base:, head:, title:, body:)
      with_error_handling { @octokit.create_pull_request(repo, base, head, title, body) }
    end

    private

    def with_error_handling
      Orchestration::Retryable.with_retries do
        yield
      rescue Octokit::TooManyRequests, Octokit::ServerError => e
        raise Orchestration::RecoverableError, "GitHub API error: #{e.message}"
      rescue Octokit::Unauthorized => e
        raise Github::Client::UnauthorizedError, "GitHub API error: #{e.message}"
      rescue Octokit::Error => e
        raise Orchestration::UnrecoverableError, "GitHub API error: #{e.message}"
      end
    end

    class UnauthorizedError < Orchestration::UnrecoverableError; end
  end
end
