module Clickup
  # Lists the folders ("projects" in ClickUp's UI) within a selected space —
  # the level between Space and List in ClickUp's real hierarchy
  # (Workspace -> Space -> Folder -> List, with folderless lists as the
  # exception living directly under a Space).
  class FetchFolders
    def self.call(space_id:, client:)
      new(space_id: space_id, client: client).call
    end

    def initialize(space_id:, client:)
      @space_id = space_id
      @client = client
    end

    def call
      Array(@client.get("/space/#{@space_id}/folder")["folders"]).map { |raw| { id: raw["id"], name: raw["name"] } }
    end
  end
end
