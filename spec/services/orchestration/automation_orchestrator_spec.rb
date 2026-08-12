require "rails_helper"

RSpec.describe Orchestration::AutomationOrchestrator do
  let(:task) do
    Clickup::Task.new(raw: { "id" => "42", "name" => "Fix bug", "text_content" => "A" * 30,
                             "url" => "https://clickup.com/t/42" })
  end

  let(:user) { create(:user) }
  let(:github_connection) { create(:github_connection, user: user) }
  let(:clickup_connection) { create(:clickup_connection, user: user) }
  let(:automation_config) { create(:automation_config, user: user) }

  let(:repo) { instance_double(Git::Repository) }
  let(:workspace_manager) { instance_double(Git::WorkspaceManager) }
  let(:invoker) { instance_double(Claude::CliInvoker) }

  before do
    github_connection
    clickup_connection
    automation_config

    allow(Orchestration::RunLock).to receive(:with_lock).and_yield
    allow(Clickup::FetchTask).to receive(:call).with("42", client: anything).and_return(task)

    allow(Git::WorkspaceManager).to receive(:new).and_return(workspace_manager)
    allow(workspace_manager).to receive(:repository).and_return(repo)
    allow(repo).to receive(:sync_default_branch!)
    allow(repo).to receive(:checkout_new_branch!)
    allow(repo).to receive(:commit_all!)
    allow(repo).to receive(:push!)
    allow(repo).to receive_messages(clean?: true, changed_files: ["app/models/user.rb"], path: "/tmp/workspace")

    allow(Claude::CliInvoker).to receive(:new).and_return(invoker)
    initial_result = Claude::Result.new(session_id: "sess1", output_text: "done", success: true, raw: {})
    resume_result = Claude::Result.new(session_id: "sess1", output_text: "fixed", success: true, raw: {})
    allow(invoker).to receive_messages(run: initial_result, resume: resume_result)

    allow(Clickup::AddTaskComment).to receive(:call)
    allow(Clickup::SetCustomField).to receive(:call)
    allow(Clickup::UpdateTaskStatus).to receive(:call)
    allow(Notifications::RunNotifier).to receive(:call)
  end

  def stub_check_runner(*results_by_call)
    check_runner = instance_double(Testing::CheckRunner)
    allow(Testing::CheckRunner).to receive(:new).and_return(check_runner)
    allow(check_runner).to receive(:call).and_return(*results_by_call)
  end

  context "happy path" do
    it "runs the full workflow and marks the run completed" do
      stub_check_runner([Testing::CheckResult.new(tool: "rubocop", passed: true, output: "", skipped: false)])

      pr = double("pr", html_url: "https://github.com/org/repo/pull/1", number: 1)
      allow(Github::PullRequestCreator).to receive(:call).and_return(pr)

      described_class.new(clickup_task_id: "42", user: user).call

      run = AutomationRun.find_by!(clickup_task_id: "42")
      expect(run.status).to eq("completed")
      expect(run.user_id).to eq(user.id)
      expect(run.pr_url).to eq("https://github.com/org/repo/pull/1")
      expect(run.pr_number).to eq(1)
      expect(run.finished_at).to be_present
      expect(ProcessedTask.find_by!(clickup_task_id: "42", user_id: user.id).status).to eq("completed")

      expect(Clickup::UpdateTaskStatus).to have_received(:call)
      expect(Notifications::RunNotifier).to have_received(:call)
    end
  end

  context "quality checks fail, get fixed on retry, then pass" do
    it "resumes the Claude session and eventually succeeds" do
      with_env("MAX_TEST_FIX_RETRIES" => "2") do
        stub_check_runner(
          [Testing::CheckResult.new(tool: "rubocop", passed: false, output: "1 offense", skipped: false)],
          [Testing::CheckResult.new(tool: "rubocop", passed: true, output: "", skipped: false)]
        )
        allow(Github::PullRequestCreator).to receive(:call).and_return(double(html_url: "url", number: 1))

        described_class.new(clickup_task_id: "42", user: user).call

        run = AutomationRun.find_by!(clickup_task_id: "42")
        expect(run.status).to eq("completed")
        expect(run.retry_count).to eq(1)
        expect(invoker).to have_received(:resume).once
        expect(run.retry_attempts.count).to eq(2)
      end
    end
  end

  context "quality checks keep failing past the retry budget" do
    it "marks the run quality_checks_failed and never creates a PR" do
      with_env("MAX_TEST_FIX_RETRIES" => "1") do
        failing = Testing::CheckResult.new(tool: "rubocop", passed: false, output: "1 offense", skipped: false)
        stub_check_runner([failing], [failing])
        allow(Github::PullRequestCreator).to receive(:call)

        described_class.new(clickup_task_id: "42", user: user).call

        run = AutomationRun.find_by!(clickup_task_id: "42")
        expect(run.status).to eq("quality_checks_failed")
        expect(run.retry_count).to eq(1)
        expect(ProcessedTask.find_by!(clickup_task_id: "42", user_id: user.id).status).to eq("failed")
        expect(Github::PullRequestCreator).not_to have_received(:call)
        expect(Notifications::RunNotifier).to have_received(:call)
          .with(hash_including(text: a_string_matching(/failed/)))
      end
    end
  end

  context "task is ineligible" do
    it "marks the run skipped without touching git" do
      ineligible_task = Clickup::Task.new(raw: { "id" => "42", "name" => "x", "text_content" => "too short" })
      allow(Clickup::FetchTask).to receive(:call).with("42", client: anything).and_return(ineligible_task)

      described_class.new(clickup_task_id: "42", user: user).call

      run = AutomationRun.find_by!(clickup_task_id: "42")
      expect(run.status).to eq("skipped")
      expect(ProcessedTask.find_by!(clickup_task_id: "42", user_id: user.id).status).to eq("skipped")
      expect(repo).not_to have_received(:checkout_new_branch!)
    end
  end

  context "an already-completed ProcessedTask exists" do
    it "does not start a new run" do
      create(:processed_task, clickup_task_id: "42", user: user, status: :completed)

      described_class.new(clickup_task_id: "42", user: user).call

      expect(AutomationRun.where(clickup_task_id: "42")).to be_empty
      expect(Clickup::FetchTask).not_to have_received(:call)
    end
  end

  context "the run lock is unavailable" do
    it "does not raise and does not create an AutomationRun" do
      allow(Orchestration::RunLock).to receive(:with_lock).and_raise(Orchestration::LockUnavailableError, "busy")

      expect { described_class.new(clickup_task_id: "42", user: user).call }.not_to raise_error
      expect(AutomationRun.where(clickup_task_id: "42")).to be_empty
    end
  end

  context "an unrecoverable error occurs mid-run" do
    it "marks the run failed with the error message" do
      allow(repo).to receive(:clean?).and_return(false)

      described_class.new(clickup_task_id: "42", user: user).call

      run = AutomationRun.find_by!(clickup_task_id: "42")
      expect(run.status).to eq("failed")
      expect(run.error_message).to include("not clean")
      expect(ProcessedTask.find_by!(clickup_task_id: "42", user_id: user.id).status).to eq("failed")
    end
  end

  context "GitHub access is revoked" do
    it "marks the github connection as needing reconnect and fails the run" do
      allow(repo).to receive(:clean?).and_raise(Github::Client::UnauthorizedError, "bad credentials")

      described_class.new(clickup_task_id: "42", user: user).call

      expect(github_connection.reload.status).to eq("needs_reconnect")
      run = AutomationRun.find_by!(clickup_task_id: "42")
      expect(run.status).to eq("failed")
    end
  end

  context "ClickUp access is revoked" do
    it "marks the clickup connection as needing reconnect and fails the run" do
      allow(Clickup::FetchTask).to receive(:call).with("42", client: anything)
                                                 .and_raise(Clickup::Client::UnauthorizedError, "bad token")

      described_class.new(clickup_task_id: "42", user: user).call

      expect(clickup_connection.reload.status).to eq("needs_reconnect")
      run = AutomationRun.find_by!(clickup_task_id: "42")
      expect(run.status).to eq("failed")
    end
  end
end
