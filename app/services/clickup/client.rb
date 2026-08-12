module Clickup
  # Thin HTTParty wrapper around the ClickUp API v2. Transient failures
  # (timeouts, 429, 5xx) are surfaced as Orchestration::RecoverableError so
  # callers can retry via Orchestration::Retryable; anything else (4xx auth/
  # validation errors) is unrecoverable.
  class Client
    include HTTParty

    base_uri "https://api.clickup.com/api/v2"

    class UnauthorizedError < Orchestration::UnrecoverableError; end

    # auth_scheme: :oauth sends "Authorization: Bearer <token>" (OAuth access
    # tokens, used by every real call site now); :personal sends the raw
    # token with no prefix (ClickUp's legacy personal-API-token convention).
    def initialize(token:, auth_scheme: :oauth)
      @token = token
      @auth_scheme = auth_scheme
    end

    def get(path, query: {})
      request(:get, path, query: query)
    end

    def post(path, body: {})
      request(:post, path, body: body.to_json)
    end

    def put(path, body: {})
      request(:put, path, body: body.to_json)
    end

    private

    def request(method, path, **options)
      Orchestration::Retryable.with_retries do
        response = self.class.public_send(
          method, path, options.merge(headers: headers, timeout: 30)
        )
        handle(response)
      rescue Timeout::Error, SocketError, HTTParty::Error => e
        raise Orchestration::RecoverableError, "ClickUp API network error: #{e.message}"
      end
    end

    def handle(response)
      case response.code
      when 200..299
        response.parsed_response
      when 401
        raise Clickup::Client::UnauthorizedError, "ClickUp API 401: #{response.body}"
      when 429, 500..599
        raise Orchestration::RecoverableError, "ClickUp API #{response.code}: #{response.body}"
      else
        raise Orchestration::UnrecoverableError, "ClickUp API #{response.code}: #{response.body}"
      end
    end

    def headers
      auth_value = @auth_scheme == :oauth ? "Bearer #{@token}" : @token
      { "Authorization" => auth_value, "Content-Type" => "application/json" }
    end
  end
end
