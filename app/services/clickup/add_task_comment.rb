module Clickup
  # Posts the PR link as a comment on the task (default delivery mode; see
  # Clickup::SetCustomField for the custom-field alternative).
  class AddTaskComment
    def self.call(task_id:, comment_text:, client:)
      new(task_id: task_id, comment_text: comment_text, client: client).call
    end

    def initialize(task_id:, comment_text:, client:)
      @task_id = task_id
      @comment_text = comment_text
      @client = client
    end

    def call
      @client.post("/task/#{@task_id}/comment", body: { comment_text: @comment_text })
    end
  end
end
