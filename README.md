# AI SWE Automation

Automates part of the software development workflow: for each user, it
polls their configured ClickUp list for a ready task, hands it to headless
[Claude Code](https://docs.claude.com/en/docs/claude-code) against their
selected GitHub repository, runs that repository's own quality checks
(retrying fixes with Claude on failure), opens a GitHub pull request,
updates the ClickUp task, and notifies the team. **It never merges a pull
request** — a human always reviews and merges.

This app is the *orchestrator*. It is a separate Rails application from
whatever codebase it automates (the "target repo").

Every user connects their own GitHub and ClickUp accounts and configures
their own repository/list entirely through the app's UI (Settings, after
signing in) — there is no shared, hardcoded target repo or ClickUp list for
the whole deployment, and no manual `.env` editing required for any of that.

## How it works

1. `SchedulerJob` runs on a cron schedule and, for every user with a
   complete and enabled automation configuration, asks that user's
   configured ClickUp list for tasks in their "ready" status and picks the
   highest-priority one that passes `Clickup::TaskEligibilityChecker` (has
   a real description, isn't tagged blocked/needs-clarification, hasn't
   been processed before).
2. `AutomationOrchestratorJob` runs `Orchestration::AutomationOrchestrator`
   for that user's task, which:
   - clones/syncs the user's selected GitHub repository into an
     app-managed workspace (`Git::WorkspaceManager`) and creates a branch
     (`ai/<task-id>-<slug>`)
   - runs `claude -p ... --dangerously-skip-permissions` against that
     workspace to implement the task
   - runs whichever of RuboCop / RSpec / Minitest / Brakeman are actually
     configured in the **target repo** (auto-detected — nothing is assumed)
   - if checks fail, resumes the same Claude session with the failure
     output and retries, up to `MAX_TEST_FIX_RETRIES`
   - on success: commits, pushes, opens a PR (flagging database migrations
     for extra-careful review) against the user's selected base branch,
     updates the ClickUp task per the user's configured status/PR-link
     settings, and notifies Slack (or email if no Slack webhook is
     configured)
   - on repeated failure: marks the run `quality_checks_failed`, notifies
     the team, and stops — **no PR is created**
3. Every step is recorded to `AutomationRun` / `ExecutionLog` /
   `RetryAttempt`, visible in the dashboard at `/automation_runs`, scoped
   to the signed-in user.

Each user's runs are serialized against each other (a per-user Redis lock
via `Orchestration::RunLock`, since each user has their own workspace),
bounded overall by `AUTOMATION_QUEUE_CONCURRENCY`.

## Limitations (by design)

- **One repository/list per user account.** Each user configures exactly
  one GitHub repository and one ClickUp list at a time. Automating a
  second repo as the same user means reconfiguring (there's no per-user
  multi-repo support); a different repo entirely is just another user
  account.
- **Never merges.** There is no merge capability anywhere in this codebase.
- **Quality gate depends on the target repo.** If the target repo has no
  RuboCop/Brakeman configured, those checks are skipped (logged, not
  failed) rather than blocking every run.
- **Ticket quality matters.** A vague or contradictory ClickUp task will
  produce a vague or wrong implementation — this automates the mechanics of
  the workflow, not product judgment.

## Requirements

- Ruby 3.4.4, Rails 8.0.x
- PostgreSQL
- Redis (Sidekiq + the per-user run lock)
- The [`claude` CLI](https://docs.claude.com/en/docs/claude-code), installed
  and authenticated on whatever host runs the `automation` Sidekiq queue
- A GitHub OAuth App and a ClickUp OAuth App registered for this
  deployment (see [Setting up OAuth apps](#setting-up-oauth-apps)) — every
  user authenticates through these, so there is no per-user manual token
  entry
- A writable, persistent directory for cloned repository workspaces (see
  `WORKSPACE_BASE_PATH`) on whatever host runs the `automation` queue

## Installation

```bash
git clone <this-repo>
cd ai_swe_automation
bundle install
cp .env.example .env   # then fill in real values, see Configuration below
bin/rails db:create db:migrate
bin/rails db:encryption:init   # generates Active Record Encryption keys —
                                 # add the output to `bin/rails credentials:edit`
                                 # under `active_record_encryption:` (once per app,
                                 # not per environment/deploy)
```

## Environment setup / Configuration guide

**GitHub, ClickUp, and target-repository configuration is no longer set via
`.env`.** Each user connects their own accounts and picks their own
repository/list through the UI after signing in (Settings). `.env` now
only holds infrastructure/deployment config and the two OAuth apps'
client credentials:

| Group | Vars | Notes |
|---|---|---|
| App | `DATABASE_URL`, `REDIS_URL`, `APP_HOST` | |
| GitHub OAuth App | `GITHUB_OAUTH_CLIENT_ID`, `GITHUB_OAUTH_CLIENT_SECRET` | see [Setting up OAuth apps](#setting-up-oauth-apps) |
| ClickUp OAuth App | `CLICKUP_OAUTH_CLIENT_ID`, `CLICKUP_OAUTH_CLIENT_SECRET` | see [Setting up OAuth apps](#setting-up-oauth-apps) |
| Git commit authorship | `GIT_AUTHOR_NAME`, `GIT_AUTHOR_EMAIL` | applies to every user's automated commits |
| Repository workspace | `WORKSPACE_BASE_PATH`, `AUTOMATION_QUEUE_CONCURRENCY` | |
| Claude | `CLAUDE_CLI_PATH`, `CLAUDE_CLI_TIMEOUT_SECONDS` | see [Connecting Claude Code](#connecting-claude-code) |
| Quality checks | `QUALITY_CHECKS`, `MAX_TEST_FIX_RETRIES` | |
| Scheduler | `POLL_INTERVAL_MINUTES` | |
| Locking | `AUTOMATION_LOCK_TTL_SECONDS` | |
| Notifications | `SLACK_WEBHOOK_URL`, `NOTIFICATION_FALLBACK_EMAIL_*`, `SMTP_*` | see [Connecting Slack](#connecting-slack) |

See [`.env.example`](.env.example) for the full list with inline
explanations. `dotenv-rails` loads `.env` in development and test only; in
production, set real environment variables on your host/platform (do not
deploy a `.env` file).

### Vars removed by this change

These `.env` variables **no longer exist** — the same configuration is now
entered once per user through the Settings UI and stored encrypted in the
database (`github_connections`, `clickup_connections`, `automation_configs`
tables), instead of once per deployment in `.env`:

| Old `.env` var | Replaced by |
|---|---|
| `GITHUB_TOKEN` | GitHub OAuth connection (Settings → GitHub) — no manual token entry |
| `TARGET_GITHUB_REPO` | Repository selector (Settings → GitHub → select repository) |
| `GITHUB_PR_BASE_BRANCH` | Branch selector (Settings → GitHub → select branch) |
| `TARGET_REPO_PATH` | App-managed workspace, cloned automatically per user/repo under `WORKSPACE_BASE_PATH` |
| `CLICKUP_API_TOKEN` | ClickUp OAuth connection (Settings → ClickUp) — no manual token entry |
| `CLICKUP_LIST_ID` | Workspace → space → list selectors (Settings → ClickUp) |
| `CLICKUP_READY_STATUS` | Ready-status selector, populated from the selected list's real statuses |
| `CLICKUP_IN_REVIEW_STATUS` | In-review-status selector, same as above |
| `CLICKUP_NEEDS_CLARIFICATION_TAGS` | "Unsafe tags" field (Settings → ClickUp) |
| `CLICKUP_PR_LINK_MODE` | PR-link-mode selector (comment / custom field) |
| `CLICKUP_PR_LINK_CUSTOM_FIELD_ID` | Custom-field selector, shown when custom-field mode is chosen |
| `UI_BASIC_AUTH_USER` / `UI_BASIC_AUTH_PASSWORD` | Real per-user accounts (sign up at `/users/new`, sign in at `/session/new`) |

## Setting up OAuth apps

This deployment needs its own GitHub OAuth App and ClickUp OAuth App —
these identify the *app*, not any individual user; every user then
authorizes through them individually.

**GitHub**: [github.com/settings/developers](https://github.com/settings/developers)
→ New OAuth App → Authorization callback URL
`http://<APP_HOST>/settings/github_connection/callback` → set
`GITHUB_OAUTH_CLIENT_ID`/`GITHUB_OAUTH_CLIENT_SECRET`.

**ClickUp**: in a ClickUp workspace → Settings → Apps → "ClickUp API" →
create an app → Redirect URL
`http://<APP_HOST>/settings/clickup_connection/callback` → set
`CLICKUP_OAUTH_CLIENT_ID`/`CLICKUP_OAUTH_CLIENT_SECRET`.

## Setting up automation as a user

After signing in (`/session/new`, or create an account at `/users/new`):

```text
Connect GitHub
      ↓
Select Repository
      ↓
Select Branch
      ↓
Connect ClickUp
      ↓
Select Workspace
      ↓
Select Project/Space
      ↓
Select List
      ↓
Configure statuses, unsafe tags, PR-link delivery
      ↓
Enable automation
```

The Settings page (`/settings/automation_config`) shows progress through
this checklist and won't let automation be enabled until every step is
complete. GitHub/ClickUp access is verified live at each selection step
(listing your real repos/workspaces/spaces/lists), not just recorded
blindly.

## Connecting Claude Code

1. Install the `claude` CLI on the host that will run the `automation`
   Sidekiq queue, and authenticate it there (interactively once, or via
   whatever non-interactive auth your Claude Code setup supports) — this
   app shells out to whatever `claude` resolves to on `PATH`
   (`CLAUDE_CLI_PATH` to point at a specific binary).
2. `CLAUDE_CLI_TIMEOUT_SECONDS` (default 1800) bounds how long a single
   Claude invocation may run before being killed and treated as a
   recoverable, retried failure.

## Connecting Slack

1. Create an [Incoming Webhook](https://api.slack.com/messaging/webhooks)
   for the channel you want notified.
2. Set `SLACK_WEBHOOK_URL`.
3. If unset, notifications fall back to email via `NOTIFICATION_FALLBACK_EMAIL_TO`
   and the `SMTP_*` vars.

## Running the scheduler

The scheduler is `SchedulerJob`, triggered on a cron via `sidekiq-cron` from
[`config/schedule.yml`](config/schedule.yml) (interval: `POLL_INTERVAL_MINUTES`,
default 5). It only runs inside a Sidekiq server process — see below. Each
run fans out over every user with a complete, enabled automation config.

## Running Sidekiq

```bash
bundle exec sidekiq -q scheduling -q default
```

The `automation` queue (where `AutomationOrchestratorJob` runs) is
configured **in code**, not via `-q` (see
[`config/initializers/sidekiq.rb`](config/initializers/sidekiq.rb)) —
concurrency is `AUTOMATION_QUEUE_CONCURRENCY` (default 5), with a per-user
Redis lock ensuring the same user's runs never overlap on their own
workspace. It starts automatically alongside any `bundle exec sidekiq`
process; you don't need to (and shouldn't) pass `-q automation` yourself.

## Running the dashboard

```bash
bin/rails server
```

Visit `/automation_runs` for a view of your own runs, their execution log,
and quality-check/retry history (scoped to the signed-in user). Visit
`/settings/automation_config` to connect GitHub/ClickUp and configure
automation.

## Troubleshooting

| Symptom | Likely cause |
|---|---|
| Run fails immediately with "claude CLI exited ..." | `claude` isn't on `PATH` for the Sidekiq process, or isn't authenticated. Check `CLAUDE_CLI_PATH`. |
| Run fails with "target repo working tree is not clean" | Something left uncommitted changes in that user's workspace (a previous crashed run). Investigate the directory under `WORKSPACE_BASE_PATH` — the app deliberately refuses to touch a dirty tree. |
| All quality checks show "skipped" | Expected if the target repo has none of RuboCop/RSpec/Minitest/Brakeman configured, or `QUALITY_CHECKS` was narrowed. Check `ToolDetector`'s output in the run's execution log. |
| Run stuck as "quality_checks_failed" | Claude couldn't fix the failures within `MAX_TEST_FIX_RETRIES`. Check the `RetryAttempt` output on the run's page, fix manually or raise the retry budget. |
| Scheduler never enqueues anything for a user | No task in their configured list has their configured ready status, their config isn't `enabled`, or every eligible task already has a `ProcessedTask` row. Check Settings for that user. |
| GitHub/ClickUp connection shows "needs reconnect" | Access was revoked or expired on the provider's side. Reconnect from the Settings page. |
| "automation run already in progress, skipping" in logs | Expected — that user's previous run still holds their lock. If no run is actually in progress, `AUTOMATION_LOCK_TTL_SECONDS` will expire the stale lock automatically. |

## Deployment

Ships with a `Dockerfile` (Rails 8 default) and expects two long-running
processes plus one-off release tasks, e.g. via a `Procfile`:

```
web: bin/rails server
worker: bundle exec sidekiq -q scheduling -q default
release: bin/rails db:migrate
```

Set all variables from `.env.example` as real environment variables on the
host/platform — never deploy a `.env` file. `WORKSPACE_BASE_PATH` must
point to a writable, persistent directory on whatever host runs the
`worker` process (not ephemeral storage that resets between deploys) —
each user's repository is cloned there on first use and reused
(fetch/reset) on subsequent runs. `config/master.key` (or
`RAILS_MASTER_KEY`) must also be present on every environment that reads
the database, since it decrypts the Active Record Encryption keys used for
stored GitHub/ClickUp tokens.

## Development

```bash
bundle exec rspec      # test suite
bin/rubocop            # this app's own style/lint
bundle exec brakeman   # this app's own security scan
```

Use `bin/rubocop`, not bare `bundle exec rubocop` — it scopes the scan to
this app's own source paths. Without that, RuboCop's directory walk
descends into `storage/workspaces/` (cloned user repos — see
[How it works](#how-it-works) above) and can crash trying to resolve *that*
repo's own `.rubocop.yml` (e.g. an `inherit_gem` this app doesn't have
installed) — `AllCops: Exclude` alone doesn't prevent this, since RuboCop's
file-type detection runs before exclusion filtering.

Note the distinction: the commands above check *this app's* code. The
quality checks the automation runs against a **target** repo
(`Testing::CheckRunner`) are a separate, auto-detected set — see
[How it works](#how-it-works).
