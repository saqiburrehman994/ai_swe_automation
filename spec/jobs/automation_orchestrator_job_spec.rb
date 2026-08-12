require "rails_helper"

RSpec.describe AutomationOrchestratorJob, type: :job do
  it "delegates to Orchestration::AutomationOrchestrator for the given user" do
    user = create(:user)
    orchestrator = instance_double(Orchestration::AutomationOrchestrator, call: nil)
    allow(Orchestration::AutomationOrchestrator).to receive(:new)
      .with(clickup_task_id: "42", user: user).and_return(orchestrator)

    described_class.perform_now(clickup_task_id: "42", user_id: user.id)

    expect(orchestrator).to have_received(:call)
  end

  it "runs on the automation queue with Sidekiq retries disabled" do
    expect(described_class.queue_name).to eq("automation")
    expect(described_class.get_sidekiq_options["retry"]).to be(false)
  end
end
