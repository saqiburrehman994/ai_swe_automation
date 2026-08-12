module Clickup
  # Lists the workspaces ("teams" in ClickUp's API) the connected account
  # belongs to, for the first step of ClickUp selection.
  class FetchWorkspaces
    def self.call(client:)
      new(client: client).call
    end

    def initialize(client:)
      @client = client
    end

    def call
      Array(@client.get("/team")["teams"]).map { |raw| { id: raw["id"], name: raw["name"] } }
    end
  end
end
