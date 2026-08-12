require "rails_helper"

RSpec.describe AutomationConfig, type: :model do
  it { is_expected.to belong_to(:user) }

  it "requires a custom field id when pr_link_mode is custom_field" do
    config = build(:automation_config, clickup_pr_link_mode: "custom_field", clickup_pr_link_custom_field_id: nil)
    expect(config).not_to be_valid
  end

  it "does not require a custom field id when pr_link_mode is comment" do
    config = build(:automation_config, clickup_pr_link_mode: "comment", clickup_pr_link_custom_field_id: nil)
    expect(config).to be_valid
  end

  describe "#complete?" do
    it "is true once both a repo and a list are selected" do
      config = build(:automation_config)
      expect(config).to be_complete
    end

    it "is false when the repo is missing" do
      config = build(:automation_config, github_repo_full_name: nil)
      expect(config).not_to be_complete
    end

    it "is false when the list is missing" do
      config = build(:automation_config, clickup_list_id: nil)
      expect(config).not_to be_complete
    end
  end

  describe "#ready_to_run?" do
    it "is true only when enabled and complete" do
      expect(build(:automation_config, enabled: true)).to be_ready_to_run
      expect(build(:automation_config, enabled: false)).not_to be_ready_to_run
      expect(build(:automation_config, enabled: true, github_repo_full_name: nil)).not_to be_ready_to_run
    end
  end

  describe "#blocking_tags" do
    it "splits, strips, and downcases the comma-separated tag list" do
      config = build(:automation_config, clickup_needs_clarification_tags: "Needs Clarification, Blocked ,,")
      expect(config.blocking_tags).to eq(["needs clarification", "blocked"])
    end
  end
end
