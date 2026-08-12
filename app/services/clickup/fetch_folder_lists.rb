module Clickup
  # Lists the lists within a selected folder.
  class FetchFolderLists
    def self.call(folder_id:, client:)
      new(folder_id: folder_id, client: client).call
    end

    def initialize(folder_id:, client:)
      @folder_id = folder_id
      @client = client
    end

    def call
      Array(@client.get("/folder/#{@folder_id}/list")["lists"]).map { |raw| { id: raw["id"], name: raw["name"] } }
    end
  end
end
