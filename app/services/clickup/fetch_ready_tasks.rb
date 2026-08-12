module Clickup
  # Lists tasks in the configured ClickUp list that are in the "ready for
  # development" status, sorted highest-priority first. ClickUp priority
  # order-index is ascending urgency (1 = urgent .. 4 = low); tasks with no
  # priority set sort last.
  class FetchReadyTasks
    def self.call(list_id:, client:, ready_status: "Ready")
      new(list_id: list_id, ready_status: ready_status, client: client).call
    end

    def initialize(list_id:, ready_status:, client:)
      @list_id = list_id
      @ready_status = ready_status
      @client = client
    end

    def call
      response = @client.get(
        "/list/#{@list_id}/task",
        query: { archived: false, include_closed: false, subtasks: true }
      )

      tasks = Array(response["tasks"]).map { |raw| Clickup::Task.new(raw: raw) }
      tasks
        .select { |task| task.status.to_s.casecmp?(@ready_status) }
        .sort_by { |task| task.priority || Float::INFINITY }
    end
  end
end
