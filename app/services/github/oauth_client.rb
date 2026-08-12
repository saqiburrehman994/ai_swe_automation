require "net/http"
require "json"

module Github
  # Hand-rolled GitHub OAuth App authorization-code flow. Kept consistent
  # with Clickup::OauthClient (there's no OAuth gem in this app for either
  # provider — see Clickup::Client for the same hand-rolled HTTP pattern).
  class OauthClient
    class Error < StandardError; end

    AUTHORIZE_URL = "https://github.com/login/oauth/authorize".freeze
    TOKEN_URL = "https://github.com/login/oauth/access_token".freeze
    SCOPE = "repo".freeze

    def initialize(client_id: ENV.fetch("GITHUB_OAUTH_CLIENT_ID"),
                   client_secret: ENV.fetch("GITHUB_OAUTH_CLIENT_SECRET"))
      @client_id = client_id
      @client_secret = client_secret
    end

    def authorize_url(redirect_uri:, state:)
      params = { client_id: @client_id, redirect_uri: redirect_uri, scope: SCOPE, state: state }
      "#{AUTHORIZE_URL}?#{URI.encode_www_form(params)}"
    end

    def exchange_code(code:, redirect_uri:)
      response = post_form(TOKEN_URL, client_id: @client_id, client_secret: @client_secret,
                                      code: code, redirect_uri: redirect_uri)

      raise Error, response["error_description"] || response["error"] if response["error"]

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
      raise Error, "GitHub OAuth request failed: #{e.message}"
    end
  end
end
