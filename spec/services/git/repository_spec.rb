require "rails_helper"
require "open3"

RSpec.describe Git::Repository do
  subject(:repo) { described_class.new(path: @work_path, base_branch: "main") }

  around do |example|
    Dir.mktmpdir do |root|
      @origin_path = File.join(root, "origin.git")
      @work_path = File.join(root, "work")

      system("git", "init", "--bare", "-q", "-b", "main", @origin_path, exception: true)
      system("git", "clone", "-q", @origin_path, @work_path, exception: true)

      Dir.chdir(@work_path) do
        File.write("README.md", "hello\n")
        system("git", "add", "README.md", exception: true)
        system("git", "-c", "user.name=Test", "-c", "user.email=test@example.com",
               "commit", "-q", "-m", "initial commit", exception: true)
        system("git", "push", "-q", "origin", "main", exception: true)
      end

      example.run
    end
  end

  describe "#clean?" do
    it "is true for an untouched checkout" do
      expect(repo.clean?).to be true
    end

    it "is false once a file changes" do
      File.write(File.join(@work_path, "README.md"), "changed\n")
      expect(repo.clean?).to be false
    end
  end

  describe "#sync_default_branch! and #checkout_new_branch!" do
    it "checks out a new branch off the synced default branch" do
      repo.sync_default_branch!
      repo.checkout_new_branch!("ai/123-do-a-thing")

      branch, = Open3.capture2("git", "branch", "--show-current", chdir: @work_path)
      expect(branch.strip).to eq("ai/123-do-a-thing")
    end
  end

  describe "#commit_all! and #push!" do
    it "commits changes and pushes the branch to origin" do
      repo.checkout_new_branch!("ai/123-do-a-thing")
      File.write(File.join(@work_path, "new_file.txt"), "content\n")

      repo.commit_all!("Add new_file.txt")
      repo.push!("ai/123-do-a-thing")

      branches, = Open3.capture2("git", "branch", "-r", chdir: @work_path)
      expect(branches).to include("origin/ai/123-do-a-thing")
    end

    it "still pushes successfully when a token is supplied (auth header on the push command only)" do
      authed_repo = described_class.new(path: @work_path, base_branch: "main", token: "test-token")
      authed_repo.checkout_new_branch!("ai/124-with-token")
      File.write(File.join(@work_path, "another_file.txt"), "content\n")
      authed_repo.commit_all!("Add another_file.txt")

      authed_repo.push!("ai/124-with-token")

      branches, = Open3.capture2("git", "branch", "-r", chdir: @work_path)
      expect(branches).to include("origin/ai/124-with-token")

      config, = Open3.capture2("git", "config", "--get", "http.extraheader", chdir: @work_path)
      expect(config).to be_empty
    end
  end

  describe "#changed_files" do
    it "lists files changed relative to the default branch" do
      repo.checkout_new_branch!("ai/123-do-a-thing")
      File.write(File.join(@work_path, "new_file.txt"), "content\n")
      repo.commit_all!("Add new_file.txt")

      expect(repo.changed_files).to eq(["new_file.txt"])
    end
  end
end
