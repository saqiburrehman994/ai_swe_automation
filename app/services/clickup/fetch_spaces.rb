module Clickup
  # Lists the spaces within a selected workspace.
  class FetchSpaces
    def self.call(workspace_id:, client:)
      new(workspace_id: workspace_id, client: client).call
    end

    def initialize(workspace_id:, client:)
      @workspace_id = workspace_id
      @client = client
    end

    def call
      Array(@client.get("/team/#{@workspace_id}/space")["spaces"]).map { |raw| { id: raw["id"], name: raw["name"] } }
    end
  end
end
