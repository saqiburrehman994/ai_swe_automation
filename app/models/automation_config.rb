class AutomationConfig < ApplicationRecord
  belongs_to :user

  validates :clickup_pr_link_mode, inclusion: { in: %w[comment custom_field] }
  validates :clickup_pr_link_custom_field_id, presence: true, if: -> { clickup_pr_link_mode == "custom_field" }

  def github_selected?
    github_repo_full_name.present?
  end

  # clickup_folder_id is nil until the project/folder step has been visited,
  # "" once the user explicitly picks "no folder — lists directly in this
  # space", or a real folder id otherwise — so nil? (not blank?) is the
  # correct "has this step been completed" check.
  def clickup_folder_chosen?
    !clickup_folder_id.nil?
  end

  def clickup_selected?
    clickup_list_id.present?
  end

  def complete?
    github_selected? && clickup_selected?
  end

  def ready_to_run?
    enabled? && complete?
  end

  def blocking_tags
    clickup_needs_clarification_tags.to_s.split(",").map { |tag| tag.strip.downcase }.reject(&:empty?)
  end
end
