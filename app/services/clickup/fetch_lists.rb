module Clickup
  # Lists the "folderless" lists that sit directly in a space (no folder
  # above them) — used when a user picks "no folder" at the project step.
  # For lists inside a folder, see Clickup::FetchFolderLists.
  class FetchLists
    def self.call(space_id:, client:)
      new(space_id: space_id, client: client).call
    end

    def initialize(space_id:, client:)
      @space_id = space_id
      @client = client
    end

    def call
      Array(@client.get("/space/#{@space_id}/list")["lists"]).map do |raw|
        { id: raw["id"], name: raw["name"] }
      end
    end
  end
end
