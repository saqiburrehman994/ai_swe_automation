module Clickup
  # Sets the PR link on a configured custom field, used when a user's
  # AutomationConfig#clickup_pr_link_mode is "custom_field" instead of the
  # default comment mode.
  class SetCustomField
    def self.call(task_id:, value:, field_id:, client:)
      new(task_id: task_id, value: value, field_id: field_id, client: client).call
    end

    def initialize(task_id:, value:, field_id:, client:)
      @task_id = task_id
      @value = value
      @field_id = field_id
      @client = client
    end

    def call
      @client.post("/task/#{@task_id}/field/#{@field_id}", body: { value: @value })
    end
  end
end
