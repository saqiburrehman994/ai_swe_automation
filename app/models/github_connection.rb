class GithubConnection < ApplicationRecord
  belongs_to :user

  encrypts :access_token
  encrypts :refresh_token

  validates :access_token, :github_login, :github_user_id, presence: true
  validates :status, inclusion: { in: %w[active needs_reconnect] }

  def needs_reconnect?
    status == "needs_reconnect"
  end
end
