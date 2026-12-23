# Software factory: prove one change first

Use `ai@devil` for supervised work. Give [Pots](pots.md) a separate
persistent account on the same machine. Each project owns its tests.
Run `just test` for a quick check and `just check` before commit.

The 2026-12-23 pilot tested the disposable VM and HTTPS proxy. Infra
`e61f7bb` built 36 Kustomizations and passed six tests. The VM also
reported an intentional failure correctly. We retired the runner and
proxy to simplify interactive work. The project checks remain.

For each task, agree on the goal, allowed paths, expected result and a
negative case. Record the revision, commands, diff and remaining risks.

## What to take from the talks

- [Dex Horthy, 4:01 and 9:20–13:05](https://ai.engineer/talks/-NFMsM2y0Vk-12-rules-software-factory-that-doesnt-ship):
  requests and incidents start work. Fast checks return errors to the
  builder before review. Plan in proportion to the cost of reversing a change.
  Show the screen before building a UI. Agree on data ownership before a migration.
- [Lauren Tan, 2:03, 6:56 and 9:40](https://ai.engineer/talks/O_zcc6Xl12g-all-code-is-slop-except-mine):
  constrain mistakes with APIs and directory boundaries. Turn repeated review
  corrections into checks. Map each feature to the steps a user takes.
  Verify the running result. Reserve formal models for costly failures such
  as duplicate job execution.

## Supervised scenarios

1. **Measure a manual run.** Record revision, elapsed time, model, cost,
   initial context size and corrections from bf. Use a fresh checkout and
   invented data. Record a failing check as well as the passing run.
2. **omni:** verify that bf can rejoin a Pots terminal after disconnecting.
   Verify that Pots cannot control the supervised OpenCode or Rex server.
   **Later, finma:** check that an import preview leaves the ledger unchanged.
   Extend `tests/test_api.py::test_import_dry_run_and_write` only if needed.
   It checks one inbox string and the duplicate count. Use a copy of `example/` and a
   synthetic statement. Call `POST /api/v1/import` with `dry_run`. Check the
   proposed amount and compare all ledger files before and after. Import on
   the copy twice. Verify that the amount appears once. Use the test client.
   Run `just check` (format, Ruff, ty, pytest, example ledger). If tests
   already cover this, link the evidence and pick a gap.
3. **infra:** compare Kustomize inputs with files in the OCI artifact.
   Use a missing branding asset as a negative case. For an approved release
   record the Flux revision and probe one user path. Example: after a Jellyfin
   update, a missing season with a declined request must be selectable.
   A pending request must block it.
4. **apex:** pick one route and two viewport sizes. Show an HTML sketch if
   the interaction changes. Test keyboard navigation, the primary action
   and one error. Attach before and after images to the review.
5. **Review after five supervised tasks.** Compare review time, first-pass
   checks, corrections, cost per accepted change and regressions after seven
   days. Require a repeatable check, a demonstrated failure and no unexplained
   file changes before trying one unattended task. Stop if review time rises.

## Keep context small

Global rules belong in omni. Each repo owns its commands and constraints.
Aim for one screen in the root `AGENTS.md`: purpose, directory map, commands,
dangerous operations and links. Load only the affected component notes.
Move resolved incidents to a runbook. Keep the check that prevents a repeat.

| Question               | Put the answer here                                                                |
| ---------------------- | ---------------------------------------------------------------------------------- |
| What must always hold? | Type, schema, test or lint check. Include the repair in the error.                 |
| Why this odd choice?   | Comment beside the constraint. Name the failure and when to remove the workaround. |
| How can I verify it?   | Feature note: entry point, fixture, action, expected result and negative case.     |
| What changed?          | Git and review evidence. Avoid comments that retell the diff.                      |

Use the infra Markdown to HTML build as the first living manual.
Read status from checks tied to a revision. Label missing evidence **unknown**.
Show the source link, last check and next manual step on each feature page.
Check links and examples in CI. Render diagrams and tables from the same data.
Keep screenshots with run artifacts. Send agents straight to the source
section. Share a generator only after two repos need the same thing.

## Model trials

Use the same fixture and checks on separate branches. Save the prompt and
evidence. Record quota failures separately.

| Access                                                                          | Proposed use                                                                                                                        |
| ------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------- |
| [ChatGPT Plus](https://help.openai.com/en/articles/11369540), one trial month   | Test Codex with account sign-in if enabled. Try the pilot first. Review before renewal.                                             |
| [Google student offer](https://one.google.com/about/google-ai-plans/), one year | Confirm the tier and limits in the account. Try Gemini on the same task or review the diff with the supported client.               |
| LiteLLM                                                                         | Meter API use separately. Use `cheap` for triage. Compare `smart` on one approved task. Check the actual fallback model and charge. |
| Claude                                                                          | Subscription cancelled. Check paid Anthropic API routes separately.                                                                 |

Keep personal sign-ins in supported clients. Do not count a subscription as
API credit. Before scheduling, test a separate `agent` key with a small budget,
one concurrent request and a rate limit. Simulate quota exhaustion. Require a
blocked report with no paid escalation.
