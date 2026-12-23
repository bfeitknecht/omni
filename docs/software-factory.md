# Software factory: prove one change first

## Work plan, 2026-12-23

### Reference repositories

1. Replace the custom downloader with normal HTTPS tools. Keep the default
   VM offline. Use a developer policy for docs, GitHub and registries.
   Test curl, Git, package downloads, denied destinations, placeholder
   substitution with synthetic keys, cancellation and an offline reboot.
2. Check internal routes in the Flux payload. Reject a missing filter on
   any rule. Test the policy with synthetic data in CI and in the guest.
3. Link each boundary to its source, test and failure case. Record the
   evidence and the limits before using either project as a template.

### Second pass: maintainability

Use the following checks instead of percentage estimates. Start with the
code that runs for every task. Keep each change independently reviewable.

| Area                 | Change                                                                               | Acceptance evidence                                                                           |
| -------------------- | ------------------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------- |
| Context              | Give each rule one home. Link the entry point to relevant sections.                  | Compare word counts for the same task before and after. Keep safety rules visible.            |
| Comments             | Audit the worker, recipes and validation scripts. Keep failure modes and reasons.    | Remove narration and stale references. Check that each retained constraint still applies.     |
| Architecture         | Separate the host launcher, guest task and VM definition.                            | Check the scripts independently. Repeat the KVM tests.                                        |
| Anti-patterns        | Replace shell text matching on structured manifests and implicit container ordering. | Reorder a fixture, remove a required field and mismatch a pin. Only the valid case passes.    |
| Self-validation      | Keep regression fixtures in the repo. Check both positive and negative cases.        | Run the same tests locally and in the offline guest.                                          |
| Developer experience | Keep public commands local to each repo. Give failures a path and repair.            | Compare `just --list` and run `just check` in each checkout.                                  |
| Living docs          | Connect a feature to its test, source and manual steps. Check rendered navigation.   | Build the site. Verify the links and exercise a local preview.                                |
| Isolation            | Bound archive and output handling. Test the boundary on failed tasks.                | Check rejection, exit status, cancellation and clean boots on devil.                          |
| Pots                 | Define the supervised report contract and exercise a second task.                    | Verify revision, worker and status outside the guest. Keep network access and scheduling off. |

For each later repo, record the baseline, a failing example, the repair and
the result. After five supervised tasks compare review time, regressions and
initial context. Require owner approval before host activation or release.

### First pass: foundations

Start with omni and infra. Defer finma. Add a queue only when another
person can check the result without the agent's chat history.

1. Audit the host account, cluster permissions and network boundary. Record
   the authority each worker needs. Do not copy the host account into a VM.
2. Build `nix run .#agent` for x86_64 Linux on devil. Require KVM. Boot
   a disposable guest with a private workspace and no network. Verify the
   boundary, execution, output and a second clean boot.
3. Give omni and infra consistent Just commands. Make `just serve` preview
   infra. Keep validation local and independent of production credentials.
4. Shorten agent entry points. Keep component rules and incident details
   available on demand. Add checks for defects that have escaped review.
5. Record evidence, gaps and the next supervised task. Keep releases,
   host activation and unattended execution behind owner approval.

## Run a worker

From a trusted omni checkout on devil, use the flake shell:

```nu
nix run .#agent
nix run .#agent -- id
just test --agent
```

`nix run .#agent` checks the boundary. With arguments it runs one command
as `worker` and returns its exit status. Omni tests the worker itself.

Each project owns its tests. In infra, `scripts/agent.sh` selects the
committed manifests, LAN template, recipes, checks and tests for `just test --agent`.
It runs `just test` in the guest. The host emits a JSON report
with the task, input revision, worker store path, elapsed seconds, exit
status and output. Read it with `just test --agent | from json` in Nushell.
The command returns the task's exit status. It excludes uncommitted edits.
Use `just check` in a trusted checkout for format, lint and docs checks.

Under `modules/packages/agent/`, `run.sh` passes NUL-separated arguments
to the VM. `guest.sh` limits output and drops privileges. `task.sh` extracts
the project as `worker` and runs the command. `test.sh` exercises that path
with literal shell characters, empty arguments and oversized input and output.

For another task use `nix run .#agent -- --archive project.tar command args`.
Supply a reviewed tar file with only the necessary sources. Do not include
credentials, `.git`, private data or a home directory. The guest extracts
the archive into its own workspace. Pass arguments directly. Use `bash -c`
explicitly for a shell script. The guest cannot prompt for input.

| Limit          | Enforcement                                                                                                                                                |
| -------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------- |
| CPU and memory | Cloud Hypervisor, KVM, 2 vCPU, 2560 MiB. Run one worker at a time on devil.                                                                                |
| Input          | 128 MiB maximum archive. Read-only task disk. No host directory mounts.                                                                                    |
| Tools          | Nix builds a read-only guest image. No guest Nix daemon or network. Add tools to `modules/packages/agent.nix`.                                             |
| Output         | A separate 4 MiB disk carries status and combined stdout/stderr. The host prints plain ASCII. Over 4 MB fails. No guest filesystem is mounted on the host. |
| Time           | Five minutes for the task. The host stops the VM after 330 seconds.                                                                                        |

The guest loses all changes at shutdown. Print `git diff --no-color` from
the guest if a task needs a reviewable text diff. Treat its output as
untrusted evidence. Never apply or execute it automatically.

### Online mode

From a trusted omni checkout on devil:

```nu
nix run .#agent -- --policy | from json
nix run .#agent -- --online curl -I https://kubernetes.io/
nix run .#agent -- --online git ls-remote https://github.com/octocat/Hello-World.git HEAD
just test --agent --online
```

`--online` comes before `--archive`. The guest runs one command as `worker`.
The coding model stays outside. Infra tests still use the offline default.

Edit [policy.json](../modules/packages/agent/policy.json) in omni. Nix
packages it with the launcher. Project files cannot change the host policy.
This follows the default-deny approach of [Docker Balanced](https://docs.docker.com/ai-governance/local/#start-from-a-preset).
Our list covers documentation, public GitHub and npm, PyPI and crates.io.
It grants GET and HEAD. GitHub also accepts POST to `git-upload-pack` for
clones and fetches. Push and package publication stay blocked.

1. Approved names resolve to guest loopback. Only online boots start a
   relay on port 443. It passes TLS through a private VM socket.
2. The [host proxy](../modules/packages/agent/proxy.py) terminates TLS.
   The guest trusts a new certificate for those names for this run only.
   The signing key stays outside. Clients with their own trust store or
   pinned certificates may fail. There is no direct network fallback.
3. The proxy checks every request before DNS, connects to a checked public
   IPv4 address and verifies upstream TLS against the requested hostname.
   Clients handle redirects. Each new destination must pass policy.
4. The proxy allows eight concurrent requests, up to 8 MiB per request
   and 64 MiB per response. The task output limit still applies. Approved
   sites can receive data through URL paths and queries. Use offline mode
   for inputs those sites must not receive.

#### Credential bindings

`services` is empty by default. No provider or personal key is enabled.
For a dedicated service, use a separate hostname and exact POST paths.
This example shows the format with a fictional endpoint:

```json
{
  "services": {
    "model.example": { "env": "MODEL_API_KEY", "paths": ["/v1/chat"] }
  }
}
```

The trusted launcher takes `AGENT_MODEL_API_KEY` from its environment.
It passes the value through a pipe to the host proxy. Never put a key in
Nix, Git or the command line. The guest sees `MODEL_API_KEY=proxy-managed`.
Only `Authorization: Bearer proxy-managed` on the bound endpoint triggers
replacement. Public reads drop credentials. A binding grants permission
to use the service. Only bind trusted endpoints that cannot echo secrets.

`just test` runs [proxy tests](../modules/packages/agent/test_proxy.py)
with synthetic values. The live VM suite checks curl, Git, package access,
blocked requests, offline reset and cancellation.

## Evidence and next step

On 2026-12-23, two clean boots on devil passed. The second guest could
not see the first marker. The worker had only loopback, no host home or
SSH agent, and no host canary variable. A failing command returned 37.
The guest rejected an invalid tar. Cancellation stopped the VM and removed
its scratch directory. At infra `d158909`, the guest built 36 Kustomizations
and passed three Jellyfin regression tests in 8 seconds. A separate fixture
lost its PNG during Flux packaging. The new gate rejected it.

The second task checked named image and CRD pins at infra `cd8f8f3`.
The host compared the reported revision with HEAD and the worker path
with the local build of omni `0133159`. Exit status was 0 in 10 seconds.
The guest built 36 Kustomizations and passed four tests. A sidecar before
the server passed. Missing and mismatched images and a wrong CRD tag failed
as expected. The local preview served all nine pages.

For a naming change, reading both naming sections used to cost 360 extra
words in Components. It now takes a link and a note about the directory
on disk. The whole file fell from 11,237 to 10,598 words. These are file
counts. Measure actual context and review time on the next three tasks.

In a disposable Git fixture, an Immich deployment without a web image
failed in five seconds. The report named the file and matched the fixture
revision. Both the report and `just test --agent` returned status 1.

A human starts the fixed recipe. The model runs outside the VM. Require
scoped model access and a worker-only execution boundary before giving
a model control of a queue.

## Audit: where authority lives

| Boundary | Finding                                                                                                                      | Worker rule                                                                                                    |
| -------- | ---------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------- |
| Host     | `ai` has its own home and no sudo. Sessions share the same UID, files and network.                                           | Keep the host controller trusted. Run project commands inside the guest.                                       |
| Forge    | The SSH push identity covers bf's repos. The GitHub API token also permits writes.                                           | Send a reviewed archive. Never forward SSH, Git credentials or the home directory. Return evidence for review. |
| Cluster  | The `view` context has `ai-operate` too. RBAC permits whole-object patches. The temporary `admin` context has cluster-admin. | Give the worker neither. Use local builds. Reserve live actions for the operator.                              |
| Network  | The host can reach internal services over Tailscale.                                                                         | No guest NIC or upstream DNS. Optional developer-controlled HTTPS policy.                                      |
| Models   | Interactive clients share a budget. Host apps can use file credentials.                                                      | Test a separate metered endpoint before introducing networked agents.                                          |

See `modules/features/agent.nix`, `docs/ai.md` and
`infra/kubernetes/applications/devil/rbac.yaml`. A project checkout can
execute code during Nix evaluation, dependency installation or a test.
Build the runner only from a trusted omni revision. Never run a task's own
flake on the host as a shortcut.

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
2. **omni:** run a known command in a disposable worker. Prove that a file
   created by the first worker does not exist in the second. Check that the
   guest cannot reach the host's home, credentials or network.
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

## Who does what

`bf → inbox → one worker on devil → project checks → primary forge → bf`

Start each task with a goal, allowed paths, an observable result, a negative
case, a time limit and a cost limit. Use a clean worktree. Stop on ambiguous
ownership, missing credentials, two failed repairs or an exhausted limit.
Report revision, diff, commands, results, evidence links and remaining risk.
Only bf approves merges and releases for queued tasks.

[Pots](pots.md) can later accept a task and report in Discord. Keep the bot
away from forge credentials. Start with a file queue. Claim a task once by ID.
After a crash check the branch and report before retrying. Test duplicate
delivery and a stopped worker before adding another bot. Use GitHub for
finma and infra, the knot for omni. Never write to a mirror.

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
