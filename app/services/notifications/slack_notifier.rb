module Notifications
  class SlackNotifier
    include HTTParty

    def self.call(text:, webhook_url: ENV.fetch("SLACK_WEBHOOK_URL"))
      new(webhook_url: webhook_url).call(text: text)
    end

    def initialize(webhook_url:)
      @webhook_url = webhook_url
    end

    def call(text:)
      Orchestration::Retryable.with_retries do
        response = self.class.post(@webhook_url, body: { text: text }.to_json,
                                                 headers: { "Content-Type" => "application/json" }, timeout: 15)
        raise Orchestration::RecoverableError, "Slack webhook #{response.code}" unless response.success?

        response
      end
    end
  end
end
