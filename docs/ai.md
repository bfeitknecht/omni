# The account `ai` on devil

The coding agents run on devil as the account `ai`. ai cannot read
`/home/bf`, has no sudo and cannot reach anti. Set up 2026-12-07.

| Area    | bf                             | ai                                                                                    |
| ------- | ------------------------------ | ------------------------------------------------------------------------------------- |
| Home    | `homeManager.default` + `user` | `homeManager.default` + `agent` + `opencode`                                          |
| Secrets | `secrets/secrets.sops.yaml`    | `secrets/ai.sops.yaml` (ai's age key + bf's keys)                                     |
| Commit  | GPG key                        | own SSH signing key ("Verified")                                                      |
| Push    | own SSH keys                   | GitHub machine user `knechtian`, per repo as collaborator; Forgejo (mirror) read only |
| Rex     | own server                     | own server; bf connects to both                                                       |
| kubectl | topf admin kubeconfig (24 h)   | ServiceAccount `ai`: view always, admin on demand (8 h)                               |

Modules: `homeManager.user` (bf: identity, keys, atuin, gpg, aichat, Tailscale
SSH entries, Rex hosts), `homeManager.opencode` (bf on anti, ai on devil),
`homeManager.agent` and `nixos.agent` (`features/agent.nix`). Repository work
goes to ai on devil. Agents on anti use bf's keys: use them only for one-off
work and for GUI apps that start a local agent.

## Forges

- Keys: `features/ai/*.pub`. The private halves and the GitHub and Forgejo
  tokens are in `ai.sops.yaml`. On GitHub (`knechtian`), `push.pub` is the
  authentication key and `signing.pub` the signing key.
- `tea` reads Forgejo as the restricted user `ai`. Nobody pushes there.
- Give push access (bf, nushell): `agent allow <repo>`. It invites
  `knechtian`. On devil it also accepts the invitation as ai and clones the
  repository to `/home/ai/Projects/<repo>`.
- Take push access away: `agent revoke <repo>`. ai can also remove itself:
  `DELETE repos/<owner>/<repo>/collaborators/knechtian`.
- Allowed since 2026-12-07: apex, bfeitknecht, exhib, finma, glob, infra,
  omni, syndicate, thyme.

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
  routes; read only). Its token is in Secret `ai-token`. Delete the Secret to
  revoke the token. ServiceAccount `ai-admin` has `cluster-admin` and no
  stored token.
- ai's `~/.config/kube/config` (sops template) has the contexts `view`
  (default) and `admin`.
- Admin for 8 h: bf runs `agent kube admin` on anti. ai then runs
  `kubectl --context admin ...`.
- The audit log names `system:serviceaccount:devil:ai` or `...:ai-admin`.

## opencode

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

## Switches

`nh os switch` needs root, so only bf runs it. ai changes the flake and
pushes; bf switches (on devil, or from anti over SSH). ai may run
`nh home switch`.
