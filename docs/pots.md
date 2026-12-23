# Pots: the agent hub with a task inbox

Design, 2026-12-23. Start after the [supervised pilot](software-factory.md). ROADMAP step 8. Open decisions
are at the end. Each one has a recommendation.

Goal (bf): one agent hub. bf puts tasks in an inbox. The hub works on them
without bf, for example at night, and reports back. The first task is an
offline infra validation. Queued tasks need a separate LiteLLM budget.

## What Pots is

Pots is the npm package `pi-durable-bot` (Crokily, MIT, command `pots`).
<https://github.com/Crokily/pi-durable-bot>, <https://pots.sh>.

- State (2026-12-16): v0.9.7 of 2026-12-15, about 460 stars, 31 open
  issues, started 2026-10-28. Fast releases, pre-1.0.
- Built on pi-durable (earendil-works/pi): every step is journaled, so the
  bot continues after a crash. It waits out usage limits and continues.
- A bot is a long-running personal agent. It reads chat apps (Slack,
  Discord, Telegram, Feishu and Lark, WeChat, email, `pots chat` in the
  terminal), keeps a SQLite log and a markdown memory, sets its own timers
  and routines, and runs child agents for long work.
- Models: pi's model layer. Subscription logins, API keys, or any
  OpenAI-compatible endpoint. So LiteLLM works.
- Tools: code mode with `bash`, `read`, `write`, `edit`, `grep`, `find`,
  `screen`, MCP servers.
- Install: Node 24, `npm install -g` or `curl | sh`, a systemd user service.
  Not in nixpkgs.

Fit for us:

| Point            | Pots                                       | Our rule                            |
| ---------------- | ------------------------------------------ | ----------------------------------- |
| Control          | full control of its user, no approval step | no force-push, no push to main      |
| Self change      | edits its own persona, skills and routines | config in omni, reviewed            |
| Install, upgrade | `npm -g`, self-upgrade                     | Nix package, flake.lock             |
| Report           | chat apps (Discord); no Tangled            | Discord `#pots`, primary forge link |
| Task queue       | timers, routines, children                 | opencode automations do this too    |

Result: opencode already does the core (a queue run on a timer, sessions
that bf watches from the iPhone, Rex and the browser). Pots adds a chat
partner with memory and judgement. Pots is useful when bf wants to talk to
the hub from a chat app. It is not necessary for the task queue.

## Design

"Pots" is the name of the hub role. Milestone 1 makes it from what exists:
opencode automations on `ai@devil`. The Pots software is a later, separate
step (decision 1).

```mermaid
flowchart LR
  bf -->|task| inbox[(inbox)]
  auto[opencode automation, ai@devil] -->|read| inbox
  auto -->|one session per task| oc[opencode server :49375]
  oc -->|key agent| gw[litellm.internal]
  oc -->|fixed task| worker[Disposable offline worker]
  worker -->|text evidence| oc
  oc -->|reviewed proposal| bf
  auto -->|report| discord[Discord #pots webhook]
  bf -.watch.-> oc
```

### Where it runs

- Milestone 1: in the account `ai` on devil. No new account, no new tag.
  ai already has forge access and the opencode server.
- With the Pots software (decision 1, decision 2): an own account `pots` on
  devil, or an own VSOS VM with `tag:pots`. Pots then has no forge keys. It
  only drives ai's opencode through its API
  (`https://devil.tailac5960.ts.net/`, opencode password in its sops file).
  A VM with `tag:pots` gets these tailnet grants only: devil:443
  (opencode), `litellm.internal`. Discord is outside the tailnet (HTTPS egress).

### The inbox

| Option            | For                                              | Against                                                         |
| ----------------- | ------------------------------------------------ | --------------------------------------------------------------- |
| `~/Projects/todo` | exists; one list for bf and agents               | free text; not a git repo yet; bf edits it only over Rex or SSH |
| Tangled issues    | from the phone (tangled.org); per repo; comments | Tangled CLI is not built (step 8); issues live on the PDS       |
| File queue        | one file per task, clear state, simple to parse  | new format; bf needs Rex or SSH to add a file                   |

Recommendation: a file queue in the todo repo now, Tangled issues later.

- `~/Projects/todo` becomes a git repo on the knot (`origin`).
- `inbox/<date>-<slug>.md`: one task. Front matter: `repo`, `goal`,
  `done-when`, `model` (approved gateway alias), `limit` (minutes).
- The run moves the file to `doing/`, then to `done/` or `blocked/`, with a
  short result at the end of the file. The commit is the log.
- bf adds a task: a commit from anti (jj), or a message in opencode on the
  iPhone ("queue: ...") that writes the file.
- Later: an issue with label `agent` on a knot repo is a task too. The
  Tangled CLI reads it. Then the file queue can go.

### How it drives opencode

- One opencode automation in the project `~/Projects/todo`, trigger cron
  (for example `0 1 * * *`, Europe/Zurich). It runs a prompt: take the
  oldest task in `inbox/`, check it, start one session in the task's repo
  with the goal, wait, write the result, report.
- One session per task, titled `pots: <slug>`. bf sees it live in the
  iPhone app, the browser, Rex and Zed. bf can stop it or write into it.
- The run handles one task at a time. At most `N` tasks per night
  (decision 4).
- Use `cheap` for triage. Select the code model from the pilot results.
  Stop when the time or cost limit expires. Keep subscription trials interactive.

### Permissions and limits

The controller must not give a queued model the host shell. Run project
commands in the disposable worker. Use `just test --agent` in infra for the first
supervised run. The guest has no forge access. Keep any future writer
outside the guest. Host permission rules below are a second check.

opencode (`opencode.json` of ai, from `features/opencode.nix`),
`permission.bash`:

- deny: `git push --force*`, `git push -f*`, `git push *+*`,
  `git push --no-verify*`, `git push * main`, `git push * master`,
  `git push --delete*`, `git reset --hard*`, `rm -rf*`, `sops -d*`,
  `nh os switch*`.
- allow: `git push -u origin pots/*`.
- ask: everything else that the automation run does not need. An
  unattended run has nobody to answer, so an ask stops the task. The task
  goes to `blocked/`.

Hard limits:

- Require forge rules or scoped credentials for `pots/<slug>` only.
  A local hook can catch mistakes. If the forge cannot enforce the limit,
  keep the diff local.
- Only bf merges queued work.
- Spend: a separate LiteLLM virtual key `agent` with its own budget (for
  example 30 USD / 30 d), `rpm_limit` and `max_parallel_requests`. No
  `models` list (a key with a list cannot call the fallbacks, infra
  COMPONENTS.md). The `clients` key stays for bf's interactive use. When
  the budget is spent, the gateway refuses, and the run reports it.
- The run stops a task after its `limit` minutes.
- Secrets: the agent reads no secrets (agents.md). ai has no sudo and no
  way to bf or anti (docs/ai.md).

### How it reports

- Discord `#pots` (private channel on bf's server; ntfy was removed on
  2026-12-18): a channel webhook, its URL in ai's sops file. One message per
  task (done, blocked, failed) and one summary in the morning, with the link
  to the PR or the session (decision 6). The Pots software later gets its own
  bot account with access to `#pots` only.
- Code: a compare link on the primary forge. GitHub for finma and infra.
  The knot for omni. Open a PR only on request.
- The task file in `done/` or `blocked/` keeps the result. With Tangled
  issues later: a comment on the issue.

## Milestone 1: one night run on infra

Done when one task goes from the inbox to a checked diff and a report, with no bf
action between.

1. todo repo on the knot with `inbox/`, `doing/`, `done/`, `blocked/` and a
   task template.
2. infra: LiteLLM key `agent` with budget.
3. omni: the key and the `#pots` webhook URL in `ai.sops.yaml`; opencode provider
   `litellm` with the key `agent` for ai; the `permission` block; the
   `pre-push` hook.
4. One queue run as ai.
5. Run the offline infra check in `nix run .#agent` on devil. Require the
   input revision, a negative case and a message in `#pots` with evidence.
6. bf reads the diff and the report in the morning. Then: tune the prompt
   and the limits, add the next task.

Needs first: verify the worker budget and GitHub branch restrictions.

## Open decisions

1. Pots software: milestone 1 with opencode automations only, Pots later
   for a chat channel (recommended); or Pots now as the hub.
2. Where Pots runs (only with Pots): own account `pots` on devil
   (recommended); own VSOS VM with `tag:pots`; inside `ai`.
3. Inbox: file queue in the todo repo now, Tangled issues later
   (recommended); free text `todo.md`; Tangled issues only (wait for the
   CLI).
4. Volume: one task per night (recommended for the first weeks); up to 3;
   no limit inside the budget.
5. Quota spent: block and report (recommended); retry next day.
6. Report: Discord `#pots` plus PRs (recommended); also chat with the Pots
   software in Discord; PRs only.
