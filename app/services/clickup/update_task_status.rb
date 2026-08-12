module Clickup
  # Transitions a task to the configured "in review" status once its PR is up.
  class UpdateTaskStatus
    def self.call(task_id:, status:, client:)
      new(task_id: task_id, status: status, client: client).call
    end

    def initialize(task_id:, status:, client:)
      @task_id = task_id
      @status = status
      @client = client
    end

    def call
      @client.put("/task/#{@task_id}", body: { status: @status })
    end
  end
end
