require "rails_helper"
require "open3"

RSpec.describe Git::WorkspaceManager do
  subject(:manager) { described_class.new(github_connection: github_connection, repo_full_name: "org/repo") }

  let(:github_connection) { instance_double(GithubConnection, access_token: "test-token", user_id: 42) }

  around do |example|
    Dir.mktmpdir do |root|
      @origin_path = File.join(root, "origin.git")
      @base_path = File.join(root, "workspaces")

      system("git", "init", "--bare", "-q", "-b", "main", @origin_path, exception: true)

      Dir.mktmpdir do |seed|
        Dir.chdir(seed) do
          system("git", "init", "-q", "-b", "main", exception: true)
          File.write("README.md", "hello\n")
          system("git", "remote", "add", "origin", @origin_path, exception: true)
          system("git", "add", "README.md", exception: true)
          system("git", "-c", "user.name=Test", "-c", "user.email=test@example.com",
                 "commit", "-q", "-m", "initial commit", exception: true)
          system("git", "push", "-q", "origin", "main", exception: true)
        end
      end

      with_env("WORKSPACE_BASE_PATH" => @base_path) { example.run }
    end
  end

  def workspace_path
    File.join(@base_path, "42", "org__repo")
  end

  it "clones the repo into a deterministic user/repo-scoped path when absent" do
    allow(manager).to receive(:clone_url).and_return(@origin_path)

    repo = manager.repository(base_branch: "main")

    expect(Dir.exist?(File.join(workspace_path, ".git"))).to be true
    expect(repo).to be_a(Git::Repository)
    expect(repo.clean?).to be true
  end

  it "fetches and resets an existing workspace instead of re-cloning, discarding leftover state" do
    allow(manager).to receive(:clone_url).and_return(@origin_path)
    manager.repository(base_branch: "main")

    File.write(File.join(workspace_path, "leftover.txt"), "stray file from a previous run\n")
    Open3.capture3("git", "checkout", "-b", "leftover-branch", chdir: workspace_path)

    repo = manager.repository(base_branch: "main")

    expect(repo.clean?).to be true
    expect(File.exist?(File.join(workspace_path, "leftover.txt"))).to be false
    branch, = Open3.capture2("git", "branch", "--show-current", chdir: workspace_path)
    expect(branch.strip).to eq("main")
    all_branches, = Open3.capture2("git", "branch", chdir: workspace_path)
    expect(all_branches).not_to include("leftover-branch")
  end

  it "lets a retry recreate a branch with the same name as one left by a previous failed run" do
    allow(manager).to receive(:clone_url).and_return(@origin_path)
    manager.repository(base_branch: "main")
    Open3.capture3("git", "checkout", "-b", "ai/123-retry-me", chdir: workspace_path)

    repo = manager.repository(base_branch: "main")

    expect { repo.checkout_new_branch!("ai/123-retry-me") }.not_to raise_error
  end

  it "never writes the auth token into the cloned repo's git config" do
    allow(manager).to receive(:clone_url).and_return(@origin_path)
    manager.repository(base_branch: "main")

    config, = Open3.capture2("git", "config", "--get", "http.extraheader", chdir: workspace_path)
    expect(config).to be_empty
  end
end
