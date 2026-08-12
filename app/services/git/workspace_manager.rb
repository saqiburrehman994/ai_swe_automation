require "open3"
require "base64"
require "fileutils"

module Git
  # Maps a user's selected GitHub repository to a persistent, app-managed
  # local clone (storage/workspaces/<user_id>/<org>__<repo>), so the
  # automation workflow no longer depends on one hardcoded TARGET_REPO_PATH
  # shared across every user. Composes Git::Repository rather than
  # replacing it — this only owns getting a clean, up-to-date checkout on
  # disk; branch/commit/push semantics still live in Git::Repository.
  class WorkspaceManager
    def self.base_path
      Rails.root.join(ENV.fetch("WORKSPACE_BASE_PATH", "storage/workspaces"))
    end

    def initialize(github_connection:, repo_full_name:)
      @github_connection = github_connection
      @repo_full_name = repo_full_name
    end

    def repository(base_branch:)
      ensure_workspace!(base_branch)
      Git::Repository.new(path: path.to_s, base_branch: base_branch, token: token)
    end

    private

    def ensure_workspace!(base_branch)
      if Dir.exist?(path.join(".git"))
        run!("fetch", "origin")
        run!("checkout", base_branch)
        run!("reset", "--hard", "origin/#{base_branch}")
        run!("clean", "-fdx")
        delete_other_local_branches!(base_branch)
      else
        FileUtils.mkdir_p(path.dirname)
        clone!
      end
    end

    # A branch left over from a previous run (e.g. one that failed after
    # creating a branch but before merging/deleting it) would otherwise
    # collide with Git::BranchNamer's deterministic name on retry — task
    # branches are single-use scaffolding for this app-managed workspace,
    # never meant to be kept around once superseded.
    def delete_other_local_branches!(base_branch)
      branches = run!("for-each-ref", "refs/heads", "--format=%(refname:short)").split("\n")
      (branches - [base_branch]).each { |branch| run!("branch", "-D", branch) }
    end

    def clone!
      run!("-c", "http.extraheader=#{auth_header}", "clone", clone_url, path.to_s, chdir: path.dirname.to_s)
    end

    def auth_header
      "AUTHORIZATION: basic #{Base64.strict_encode64("x-access-token:#{token}")}"
    end

    def clone_url
      "https://github.com/#{@repo_full_name}.git"
    end

    def token
      @github_connection.access_token
    end

    def path
      self.class.base_path.join(@github_connection.user_id.to_s, @repo_full_name.gsub("/", "__"))
    end

    def run!(*command, chdir: path.to_s)
      stdout, stderr, status = Open3.capture3(Orchestration::SubprocessEnv.sanitized, "git", *command,
                                              chdir: chdir, unsetenv_others: true)
      unless status.success?
        raise Orchestration::UnrecoverableError, "workspace git command failed: git #{command.join(' ')}\n#{stderr}"
      end

      stdout
    end
  end
end
