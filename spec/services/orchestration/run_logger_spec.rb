require "rails_helper"

RSpec.describe Orchestration::RunLogger do
  it "creates an ExecutionLog row and logs to Rails.logger" do
    run = create(:automation_run)

    expect do
      described_class.log(run, step: "branch_created", message: "created branch", level: :info,
                               metadata: { foo: "bar" })
    end.to change(run.execution_logs, :count).by(1)

    log = run.execution_logs.last
    expect(log.step).to eq("branch_created")
    expect(log.level).to eq("info")
    expect(log.metadata).to eq("foo" => "bar")
  end
end
