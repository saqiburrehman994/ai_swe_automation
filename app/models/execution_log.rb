class ExecutionLog < ApplicationRecord
  belongs_to :automation_run

  enum :level, { debug: 0, info: 1, warn: 2, error: 3 }

  validates :step, presence: true
  validates :occurred_at, presence: true
end
