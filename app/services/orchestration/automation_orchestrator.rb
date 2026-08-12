module Orchestration
  # Sequences a single ClickUp task through the full automation workflow:
  # eligibility check -> branch -> Claude -> quality checks (with a bounded
  # fix-retry loop) -> PR -> ClickUp update -> notification. Never merges.
  #
  # All GitHub/ClickUp/repo configuration comes from the given user's saved
  # connections (GithubConnection, ClickupConnection, AutomationConfig)
  # rather than ENV. Runs are serialized per-user by RunLock, since each
  # user now has their own workspace (Git::WorkspaceManager) rather than
  # sharing one global working directory.
  class AutomationOrchestrator
    def initialize(clickup_task_id:, user:)
      @clickup_task_id = clickup_task_id
      @user = user
      @config = user.automation_config
      @github_connection = user.github_connection
      @clickup_connection = user.clickup_connection
    end

    def call
      Orchestration::RunLock.with_lock(lock_key: "ai_swe_automation:run_lock:user:#{@user.id}") { perform }
    rescue Orchestration::LockUnavailableError => e
      Rails.logger.info("[AutomationOrchestrator] #{e.message}")
    end

    private

    def perform
      return if blocked_by_existing_processed_task?

      processed_task = find_or_create_processed_task!
      start_run!(processed_task)

      task = fetch_and_validate_task!(processed_task)
      execute_workflow!(processed_task, task) if task
    rescue Github::Client::UnauthorizedError
      @github_connection.update!(status: "needs_reconnect")
      handle_failure!(processed_task, "GitHub access was revoked or expired — reconnect required")
    rescue Clickup::Client::UnauthorizedError
      @clickup_connection.update!(status: "needs_reconnect")
      handle_failure!(processed_task, "ClickUp access was revoked or expired — reconnect required")
    rescue Orchestration::UnrecoverableError, StandardError => e
      handle_failure!(processed_task, e)
    end

    def fetch_and_validate_task!(processed_task)
      task = Clickup::FetchTask.call(@clickup_task_id, client: clickup_client)
      @automation_run.update!(clickup_task_name: task.name)

      eligibility = Clickup::TaskEligibilityChecker.call(task, blocking_tags: @config.blocking_tags)
      return task if eligibility.eligible?

      finish_as_skipped!(processed_task, eligibility.reason)
      nil
    end

    def execute_workflow!(processed_task, task)
      branch_name = create_branch!(task)
      session_id = run_claude!(task)
      check_results = quality_check_loop!(session_id)

      return finish_as_failed!(processed_task, failure_reason) if failing_results(check_results).any?

      open_pull_request!(task, branch_name, check_results)
      update_clickup!(task)
      notify!(task)
      finish_as_completed!(processed_task)
    end

    def failure_reason
      "quality checks failed after #{@automation_run.retry_count} retries"
    end

    def blocked_by_existing_processed_task?
      existing = ProcessedTask.find_by(clickup_task_id: @clickup_task_id, user_id: @user.id)
      existing && %w[picked in_progress completed].include?(existing.status)
    end

    def find_or_create_processed_task!
      ProcessedTask.find_or_create_by!(clickup_task_id: @clickup_task_id, user_id: @user.id) do |pt|
        pt.status = :picked
      end
    end

    def start_run!(processed_task)
      @automation_run = AutomationRun.create!(
        clickup_task_id: @clickup_task_id, user_id: @user.id, status: :pending, started_at: Time.current
      )
      processed_task.update!(automation_run: @automation_run, status: :in_progress)
      log("run_started", "Automation run started for ClickUp task #{@clickup_task_id}")
    end

    def create_branch!(task)
      @automation_run.update!(status: :validating)

      repo = repository
      raise Orchestration::UnrecoverableError, "target repo working tree is not clean, aborting" unless repo.clean?

      branch_name = Git::BranchNamer.call(task_id: task.id, task_title: task.name)
      repo.sync_default_branch!
      repo.checkout_new_branch!(branch_name)

      @automation_run.update!(branch_name: branch_name, status: :branch_created)
      log("branch_created", "Created branch #{branch_name}")
      branch_name
    end

    def run_claude!(task)
      @automation_run.update!(status: :claude_running)
      result = claude_invoker.run(Claude::PromptBuilder.initial_prompt(task))
      @automation_run.update!(claude_session_id: result.session_id)
      log("claude_run_started", "Claude session #{result.session_id} started")
      result.session_id
    end

    def quality_check_loop!(session_id)
      @automation_run.update!(status: :quality_checks_running)
      results = run_and_record_checks!(attempt_number: 1)
      max_retries = ENV.fetch("MAX_TEST_FIX_RETRIES", 3).to_i

      while failing_results(results).any? && @automation_run.retry_count < max_retries
        session_id = fix_and_recheck!(session_id, failing_results(results))
        results = run_and_record_checks!(attempt_number: @automation_run.retry_count + 1)
      end

      results
    end

    def failing_results(results)
      results.reject { |r| r.passed? || r.skipped? }
    end

    def fix_and_recheck!(session_id, failed)
      @automation_run.update!(status: :fixing, retry_count: @automation_run.retry_count + 1)
      log("retry_attempt", "Retry #{@automation_run.retry_count}: fixing #{failed.map(&:tool).join(', ')}")

      result = claude_invoker.resume(session_id, Claude::PromptBuilder.fix_prompt(failed))
      result.session_id
    end

    def run_and_record_checks!(attempt_number:)
      results = Testing::CheckRunner.new(repo_path: repository.path).call

      results.each do |result|
        @automation_run.retry_attempts.create!(
          check_type: result.tool, attempt_number: attempt_number,
          passed: result.passed?, output: result.output
        )
      end

      if results.all? { |r| r.passed? || r.skipped? }
        log("quality_checks_passed", "All quality checks passed on attempt #{attempt_number}")
      else
        log("quality_checks_failed", "Quality checks failed on attempt #{attempt_number}", level: :warn)
      end

      results
    end

    def open_pull_request!(task, branch_name, check_results)
      repo = repository
      repo.commit_all!("[#{task.id}] #{task.name}")
      repo.push!(branch_name)
      log("branch_pushed", "Pushed #{branch_name}")

      pr = create_pull_request(task, branch_name, check_results, repo.changed_files)

      @automation_run.update!(pr_url: pr.html_url, pr_number: pr.number, status: :pr_created)
      log("pull_request_created", "Created PR #{pr.html_url}")
    end

    def create_pull_request(task, branch_name, check_results, changed_files)
      Github::PullRequestCreator.call(
        branch_name: branch_name, task: task, check_results: check_results,
        diff_summary: Git::DiffSummarizer.call(changed_files),
        repo: @config.github_repo_full_name, base_branch: @config.github_base_branch, client: github_client
      )
    end

    def update_clickup!(task)
      if @config.clickup_pr_link_mode == "custom_field"
        Clickup::SetCustomField.call(task_id: task.id, value: @automation_run.pr_url,
                                     field_id: @config.clickup_pr_link_custom_field_id, client: clickup_client)
      else
        Clickup::AddTaskComment.call(task_id: task.id,
                                     comment_text: "Pull request ready for review: #{@automation_run.pr_url}",
                                     client: clickup_client)
      end

      Clickup::UpdateTaskStatus.call(task_id: task.id, status: @config.clickup_in_review_status, client: clickup_client)
      log("clickup_updated", "Updated ClickUp task #{task.id} with PR link and status")
    end

    def notify!(task)
      Notifications::RunNotifier.call(
        automation_run: @automation_run,
        text: "PR ready for review: #{task.name}\n#{@automation_run.pr_url}"
      )
      @automation_run.update!(status: :notified)
      log("notification_sent", "Sent PR-ready notification")
    end

    def finish_as_skipped!(processed_task, reason)
      @automation_run.update!(status: :skipped, error_message: reason, finished_at: Time.current)
      processed_task.update!(status: :skipped)
      log("run_skipped", "Task ineligible: #{reason}")
    end

    def finish_as_failed!(processed_task, reason)
      @automation_run.update!(status: :quality_checks_failed, error_message: reason, finished_at: Time.current)
      processed_task.update!(status: :failed)
      log("run_failed", reason, level: :error)
      notify_failure(reason)
    end

    def finish_as_completed!(processed_task)
      @automation_run.update!(status: :completed, finished_at: Time.current)
      processed_task.update!(status: :completed)
      log("run_completed", "Automation run completed successfully")
    end

    def handle_failure!(processed_task, error)
      message = error.is_a?(Exception) ? "#{error.class}: #{error.message}" : error.to_s
      backtrace = error.is_a?(Exception) ? error.backtrace&.first(10)&.join("\n") : nil
      Rails.logger.error("[AutomationOrchestrator] #{message}\n#{backtrace}")

      if @automation_run
        @automation_run.update!(status: :failed, error_message: message, finished_at: Time.current)
        log("run_failed", message, level: :error)
      end

      processed_task&.update!(status: :failed)
    end

    def notify_failure(reason)
      Notifications::RunNotifier.call(automation_run: @automation_run, text: "Automation run failed: #{reason}")
    rescue StandardError => e
      Rails.logger.error("[AutomationOrchestrator] failed to send failure notification: #{e.message}")
    end

    def log(step, message, level: :info, metadata: {})
      Orchestration::RunLogger.log(@automation_run, step: step, message: message, level: level, metadata: metadata)
    end

    def clickup_client
      @clickup_client ||= Clickup::Client.new(token: @clickup_connection.access_token, auth_scheme: :oauth)
    end

    def github_client
      @github_client ||= Github::Client.new(token: @github_connection.access_token)
    end

    def repository
      @repository ||= Git::WorkspaceManager.new(
        github_connection: @github_connection, repo_full_name: @config.github_repo_full_name
      ).repository(base_branch: @config.github_base_branch)
    end

    def claude_invoker
      Claude::CliInvoker.new(repo_path: repository.path)
    end
  end
end
