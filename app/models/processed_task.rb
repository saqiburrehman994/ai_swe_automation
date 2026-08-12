class ProcessedTask < ApplicationRecord
  belongs_to :automation_run, optional: true
  belongs_to :user, optional: true

  enum :status, { picked: 0, in_progress: 1, completed: 2, failed: 3, skipped: 4 }

  validates :clickup_task_id, presence: true, uniqueness: { scope: :user_id }
end
