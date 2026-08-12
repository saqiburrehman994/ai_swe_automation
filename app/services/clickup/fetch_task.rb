module Clickup
  # Fetches a single task's full details by id — used by the orchestrator,
  # which only receives a task id from the scheduler job.
  class FetchTask
    def self.call(task_id, client:)
      new(task_id, client: client).call
    end

    def initialize(task_id, client:)
      @task_id = task_id
      @client = client
    end

    def call
      Clickup::Task.new(raw: @client.get("/task/#{@task_id}"))
    end
  end
end
