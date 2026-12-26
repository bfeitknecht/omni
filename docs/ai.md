# The account `ai` on devil

The coding agents run on devil as the account `ai`. ai cannot read
`/home/bf`, has no sudo and cannot reach anti. Set up 2026-12-07.

| Area    | bf                             | ai                                                                        |
| ------- | ------------------------------ | ------------------------------------------------------------------------- |
| Home    | `homeManager.default` + `user` | `homeManager.default` + `agent` + `opencode`                              |
| Secrets | `secrets/secrets.sops.yaml`    | `secrets/ai.sops.yaml` (ai's age key + bf's keys)                         |
| Commit  | GPG key                        | own SSH signing key ("Verified")                                          |
| Push    | own SSH keys                   | own SSH key on bf's GitHub and Tangled profiles; bf's GitHub token for gh |
| Rex     | own server                     | own server; bf connects to both                                           |
| kubectl | topf admin kubeconfig (24 h)   | `view` includes patch access to workloads and Flux. Admin lasts 8 h.      |

Modules: `homeManager.user` (bf: identity, keys, atuin, gpg, aichat, Tailscale
SSH entries, Rex hosts), `homeManager.opencode` (bf on anti, ai on devil),
`homeManager.agent` and `nixos.agent` (`features/agent.nix`). Repository work
goes to ai on devil. Agents on anti use bf's keys: use them only for one-off
work and for GUI apps that start a local agent.

## Forges

- Keys: `features/ai/*.pub`. The private halves and the GitHub token are in
  `ai.sops.yaml`. On bf's Tangled profile, `push.pub` is an authentication
  key and `signing.pub` a signing key. The same holds on bf's GitHub profile.
- GitHub is primary for apex, exhib, finma, glob, infra, spicky, syndicate,
  thyme, and new repos such as polyphony. ai clones and pushes over SSH with
  `push.pub` (since 2026-12-18). The key on bf's profile gives push on every
  GitHub repo of bf: there is no per-repo access. `gh` (API: workflows, issues,
  pull requests) uses a fine-grained token of bf's account (`github/token` in
  `ai.sops.yaml`), only for the listed repos.
  A GitHub workflow (infra `mirror-knot.yaml`) copies them to the knot on every push. Nobody pushes to the
  knot copy.
- cv, omni and personal projects live on the knot (cv and omni: a spindle
  workflow mirrors them to GitHub). ai pushes to the knot with
  `push.pub`. The key on bf's profile gives push on every knot repo of bf:
  there is no per-repo access.

## Rex

- devil runs `services.rex.loginServer` (`hosts/devil.nix`) on
  `https://devil.tailac5960.ts.net:7297` (Tailscale Serve). It hands each
  connection to the personal server of the account, `bf` (default) or `ai`.
  Both accounts accept `tailscale:bfeitknecht@github`.
- Rex hosts on anti: `devil` (bf) and `ai`. Fallback: `ssh://devil`,
  `ssh://ai@devil`.
- anti must stay user-owned (no tag). Tailscale Serve forwards no identity
  for tagged devices.

## kubectl

- infra (`applications/devil/rbac.yaml`): ServiceAccount `ai` has ClusterRole
  `view` plus `ai-view-cluster` (nodes, PVs, StorageClasses, CRDs, Gateway API
  routes; read only). `ai-operate` also grants patch access to Flux objects
  and workloads across namespaces. RBAC does not restrict patches to restart
  or reconcile annotations. The `view` context can write. Never give this
  context to unattended agents. Its token is in Secret `ai-token`. Delete the Secret to
  revoke the token. ServiceAccount `ai-admin` has `cluster-admin` and no
  stored token.
- ai's `~/.config/kube/config` (sops template) has the contexts `view`
  (default) and `admin`.
- Admin for 8 h: bf runs `agent kube admin` on anti. ai then runs
  `kubectl --context admin ...`.
- The audit log names `system:serviceaccount:devil:ai` or `...:ai-admin`.

## OpenCode

- One server: ai's managed background service on 127.0.0.1:49375. The user
  unit `opencode-serve` starts it at boot (`features/agent.nix`, linger).
  CLI, Zed, browser and remote TUIs share it.
- Tailscale Serve exposes it on port 443 (`hosts/devil.nix`):
  `https://devil.tailac5960.ts.net/`, tailnet only.
- Browser: `ssh ai@devil opencode pair --url https://devil.tailac5960.ts.net`
  prints a one-time link (5 min). The cookie lasts 30 days.
- Remote TUI on anti: `opencode --server https://devil.tailac5960.ts.net`
  with `OPENCODE_PASSWORD` set. bf sets the password with
  `opencode service set password` (stdin over SSH, never in argv on anti).
  A new password signs out every browser.
- Do not start a separate `opencode serve`: it makes a new password at each
  start.

## Resource limits

On devil, run heavy commands as `ai` with `agent-check`, for example
`agent-check just check`. All sessions share one scope. A second check fails
while the first runs. The scope allows 2500 MiB of RAM, no swap and two CPUs.
This leaves room for SSH and OpenCode under the 5 GiB account limit.
The scope covers the command and its children. It cannot limit work that a
separate daemon runs. Go tools also get a soft 1500 MiB heap target and two
execution threads by default.

## Switches

`nh os switch` needs root, so only bf runs it. ai changes the flake and
pushes; bf switches (on devil, or from anti over SSH). ai may run
`nh home switch`.
