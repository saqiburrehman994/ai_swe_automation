class User < ApplicationRecord
  has_secure_password

  has_one :github_connection, dependent: :destroy
  has_one :clickup_connection, dependent: :destroy
  has_one :automation_config, dependent: :destroy
  has_many :automation_runs, dependent: :nullify
  has_many :processed_tasks, dependent: :nullify

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :email, presence: true, uniqueness: true,
                    format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8 }, allow_nil: true
end
