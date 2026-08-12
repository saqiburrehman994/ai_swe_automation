module Clickup
  # Read-only wrapper around a raw ClickUp task JSON payload.
  Task = Struct.new(:raw, keyword_init: true) do
    def id
      raw["id"]
    end

    def name
      raw["name"]
    end

    def description
      raw["text_content"] || raw["description"]
    end

    def url
      raw["url"]
    end

    def status
      raw.dig("status", "status")
    end

    def priority
      raw.dig("priority", "orderindex")&.to_i
    end

    def tags
      Array(raw["tags"]).map { |tag| tag["name"] }
    end

    def comments
      Array(raw["comments"])
    end
  end
end
