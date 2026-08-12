require "rails_helper"

RSpec.describe Clickup::Client do
  subject(:client) { described_class.new(token: "test-token") }

  describe "#get" do
    it "sends the token as a Bearer token by default (OAuth)" do
      stub_request(:get, "https://api.clickup.com/api/v2/list/123/task")
        .with(headers: { "Authorization" => "Bearer test-token" })
        .to_return(status: 200, body: { tasks: [] }.to_json, headers: { "Content-Type" => "application/json" })

      expect(client.get("/list/123/task")).to eq("tasks" => [])
    end

    it "sends the raw token with no prefix when auth_scheme: :personal" do
      personal_client = described_class.new(token: "test-token", auth_scheme: :personal)
      stub_request(:get, "https://api.clickup.com/api/v2/list/123/task")
        .with(headers: { "Authorization" => "test-token" })
        .to_return(status: 200, body: { tasks: [] }.to_json, headers: { "Content-Type" => "application/json" })

      expect(personal_client.get("/list/123/task")).to eq("tasks" => [])
    end

    it "raises UnauthorizedError on a 401 response" do
      stub_request(:get, "https://api.clickup.com/api/v2/list/123/task")
        .to_return(status: 401, body: "unauthorized")

      expect { client.get("/list/123/task") }.to raise_error(Clickup::Client::UnauthorizedError)
    end

    it "raises UnrecoverableError on a 4xx response" do
      stub_request(:get, "https://api.clickup.com/api/v2/list/123/task")
        .to_return(status: 404, body: "not found")

      expect { client.get("/list/123/task") }.to raise_error(Orchestration::UnrecoverableError)
    end

    it "retries and eventually raises RecoverableError on repeated 5xx responses" do
      stub_request(:get, "https://api.clickup.com/api/v2/list/123/task")
        .to_return(status: 500, body: "server error")

      expect { client.get("/list/123/task") }.to raise_error(Orchestration::RecoverableError)
      expect(WebMock).to have_requested(:get, "https://api.clickup.com/api/v2/list/123/task").times(3)
    end
  end
end
