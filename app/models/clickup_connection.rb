class ClickupConnection < ApplicationRecord
  belongs_to :user

  encrypts :access_token

  validates :access_token, presence: true
  validates :status, inclusion: { in: %w[active needs_reconnect] }

  def needs_reconnect?
    status == "needs_reconnect"
  end
end
