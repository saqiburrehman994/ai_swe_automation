require "net/http"
require "json"

module Clickup
  # Hand-rolled ClickUp OAuth flow — there's no ClickUp OAuth gem, and this
  # mirrors the same authorization-code exchange pattern as Github::OauthClient.
  class OauthClient
    class Error < StandardError; end

    AUTHORIZE_URL = "https://app.clickup.com/api".freeze
    TOKEN_URL = "https://api.clickup.com/api/v2/oauth/token".freeze

    def initialize(client_id: ENV.fetch("CLICKUP_OAUTH_CLIENT_ID"),
                   client_secret: ENV.fetch("CLICKUP_OAUTH_CLIENT_SECRET"))
      @client_id = client_id
      @client_secret = client_secret
    end

    def authorize_url(redirect_uri:, state:)
      params = { client_id: @client_id, redirect_uri: redirect_uri, state: state }
      "#{AUTHORIZE_URL}?#{URI.encode_www_form(params)}"
    end

    def exchange_code(code:)
      response = post_form(TOKEN_URL, client_id: @client_id, client_secret: @client_secret, code: code)
      raise Error, response["err"] if response["err"]

      response
    end

    private

    def post_form(url, params)
      uri = URI(url)
      request = Net::HTTP::Post.new(uri)
      request["Accept"] = "application/json"
      request.set_form_data(params)

      http_response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) { |http| http.request(request) }
      JSON.parse(http_response.body)
    rescue JSON::ParserError, SocketError, Timeout::Error => e
      raise Error, "ClickUp OAuth request failed: #{e.message}"
    end
  end
end
