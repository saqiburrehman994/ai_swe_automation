class AutomationRun < ApplicationRecord
  belongs_to :user, optional: true

  has_many :execution_logs, dependent: :destroy
  has_many :retry_attempts, dependent: :destroy
  has_one :processed_task, dependent: :nullify

  enum :status, {
    pending: 0,
    validating: 1,
    skipped: 2,
    branch_created: 3,
    claude_running: 4,
    quality_checks_running: 5,
    fixing: 6,
    quality_checks_failed: 7,
    pr_created: 8,
    notified: 9,
    completed: 10,
    failed: 11
  }

  validates :clickup_task_id, presence: true
end
