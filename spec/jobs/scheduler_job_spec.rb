require "rails_helper"

RSpec.describe SchedulerJob, type: :job do
  include ActiveJob::TestHelper

  def task_double(id, eligible:)
    Clickup::Task.new(raw: { "id" => id, "name" => "Task #{id}", "text_content" => "A" * 30 }).tap do |task|
      allow(Clickup::TaskEligibilityChecker).to receive(:call).with(task, blocking_tags: anything)
                                                              .and_return(double(eligible?: eligible, reason: nil))
    end
  end

  let(:user) { create(:user) }

  before do
    create(:github_connection, user: user)
    create(:clickup_connection, user: user)
    create(:automation_config, user: user, enabled: true)
  end

  it "enqueues AutomationOrchestratorJob for the first eligible, unprocessed task" do
    eligible_task = task_double("2", eligible: true)
    allow(Clickup::FetchReadyTasks).to receive(:call).and_return([task_double("1", eligible: false), eligible_task])

    expect { described_class.perform_now }.to have_enqueued_job(AutomationOrchestratorJob)
      .with(clickup_task_id: "2", user_id: user.id)
  end

  it "skips tasks that already have a ProcessedTask record for that user" do
    create(:processed_task, clickup_task_id: "1", user: user)
    eligible_task = task_double("1", eligible: true)
    allow(Clickup::FetchReadyTasks).to receive(:call).and_return([eligible_task])

    expect { described_class.perform_now }.not_to have_enqueued_job(AutomationOrchestratorJob)
  end

  it "enqueues nothing when no task is eligible" do
    allow(Clickup::FetchReadyTasks).to receive(:call).and_return([task_double("1", eligible: false)])

    expect { described_class.perform_now }.not_to have_enqueued_job(AutomationOrchestratorJob)
  end

  it "skips users whose automation config is incomplete" do
    incomplete_user = create(:user)
    create(:github_connection, user: incomplete_user)
    create(:clickup_connection, user: incomplete_user)
    create(:automation_config, user: incomplete_user, enabled: true, github_repo_full_name: nil)
    allow(Clickup::FetchReadyTasks).to receive(:call).and_return([])

    described_class.perform_now

    expect(Clickup::FetchReadyTasks).to have_received(:call)
      .with(hash_including(list_id: user.automation_config.clickup_list_id)).once
  end

  it "skips users whose ClickUp connection needs reconnecting" do
    user.clickup_connection.update!(status: "needs_reconnect")
    allow(Clickup::FetchReadyTasks).to receive(:call)

    described_class.perform_now

    expect(Clickup::FetchReadyTasks).not_to have_received(:call)
  end

  it "does not enqueue for a disabled config" do
    user.automation_config.update!(enabled: false)
    allow(Clickup::FetchReadyTasks).to receive(:call)

    described_class.perform_now

    expect(Clickup::FetchReadyTasks).not_to have_received(:call)
  end
end
