require "open3"
require "base64"

module Git
  # Open3-wrapped git operations scoped to a single working directory. All
  # commands run with cwd set to that directory — never this app's own repo.
  class Repository
    attr_reader :default_branch, :path

    def initialize(path:, base_branch:, token: nil,
                   author_name: ENV.fetch("GIT_AUTHOR_NAME", "AI SWE Automation"),
                   author_email: ENV.fetch("GIT_AUTHOR_EMAIL", "automation@example.com"))
      @path = path
      @default_branch = base_branch
      @token = token
      @author_name = author_name
      @author_email = author_email
    end

    def clean?
      status, = run("git", "status", "--porcelain")
      status.strip.empty?
    end

    def sync_default_branch!
      run!("git", "fetch", "origin")
      run!("git", "checkout", default_branch)
      run!("git", "pull", "origin", default_branch)
    end

    def checkout_new_branch!(branch_name)
      run!("git", "checkout", "-b", branch_name)
    end

    def commit_all!(message)
      run!("git", "add", "-A")
      run!("git", "-c", "user.name=#{@author_name}", "-c", "user.email=#{@author_email}",
           "commit", "-m", message)
    end

    def push!(branch_name)
      run!(*push_command(branch_name))
    end

    def changed_files
      output, = run!("git", "diff", "--name-only", "#{default_branch}...HEAD")
      output.split("\n").map(&:strip).reject(&:empty?)
    end

    private

    # git-credential-helper has no cached GitHub credentials in this
    # non-interactive environment, so pushes must authenticate explicitly
    # with the connection's access token (the same one used for PR
    # creation). Passed via -c on this single command rather than written
    # into the repo's git config, so the token never touches disk.
    def push_command(branch_name)
      base = ["git", "push", "origin", branch_name]
      return base if @token.blank?

      ["git", "-c", "http.extraheader=#{auth_header}", "push", "origin", branch_name]
    end

    def auth_header
      "AUTHORIZATION: basic #{Base64.strict_encode64("x-access-token:#{@token}")}"
    end

    def run(*command)
      stdout, stderr, status = Open3.capture3(Orchestration::SubprocessEnv.sanitized, *command,
                                              chdir: @path, unsetenv_others: true)
      [stdout, stderr, status]
    end

    def run!(*command)
      stdout, stderr, status = run(*command)
      unless status.success?
        raise Orchestration::UnrecoverableError,
              "git command failed: #{command.join(' ')}\n#{stderr}"
      end
      [stdout, stderr]
    end
  end
end
