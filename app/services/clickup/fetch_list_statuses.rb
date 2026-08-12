module Clickup
  # Lists the workflow statuses configured on a selected list — used to let
  # a user pick their exact "ready" and "in review" status names rather than
  # guessing/typing them, and doubles as the access-verification call for
  # the list-selection step.
  class FetchListStatuses
    def self.call(list_id:, client:)
      new(list_id: list_id, client: client).call
    end

    def initialize(list_id:, client:)
      @list_id = list_id
      @client = client
    end

    def call
      Array(@client.get("/list/#{@list_id}")["statuses"]).pluck("status")
    end
  end
end
