class RetryAttempt < ApplicationRecord
  belongs_to :automation_run

  validates :check_type, presence: true
  validates :attempt_number, presence: true
end
