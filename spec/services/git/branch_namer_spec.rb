require "rails_helper"

RSpec.describe Git::BranchNamer do
  it "builds a branch name from task id and parameterized title" do
    expect(described_class.call(task_id: "123", task_title: "Fix the Login Bug!!")).to eq("ai/123-fix-the-login-bug")
  end

  it "caps the branch name length" do
    long_title = "a" * 100
    branch = described_class.call(task_id: "123", task_title: long_title)
    expect(branch.length).to be <= Git::BranchNamer::MAX_LENGTH
  end
end
