# Separation of concerns: the account `ai` on devil

Temporary working document. Delete it when all phases are done; ROADMAP.md
keeps the summary.

## Target

| Area    | bf                             | ai (coding agents on devil)                                                           |
| ------- | ------------------------------ | ------------------------------------------------------------------------------------- |
| Home    | `homeManager.default` + `user` | `homeManager.default` + `agent` (+ `opencode`)                                        |
| Secrets | `secrets/secrets.sops.yaml`    | `secrets/ai.sops.yaml` (ai's age key + bf's keys)                                     |
| Commit  | GPG key                        | own SSH signing key ("Verified")                                                      |
| Push    | own SSH keys                   | GitHub machine user `knechtian`, per repo as collaborator; Forgejo (mirror) read only |
| Rex     | own server                     | own server; bf connects to both                                                       |
| kubectl | topf admin kubeconfig (24 h)   | ServiceAccount `ai`: view always, admin on demand (8 h)                               |
| Reach   | anti, devil                    | devil only; no sudo; cannot read `/home/bf`                                           |

Module layout: `homeManager.default` (every account), `homeManager.user` (bf:
identity, keys, atuin, gpg, aichat, Tailscale SSH entries, Rex hosts),
`homeManager.opencode` (bf on anti, ai on devil), `homeManager.agent` and
`nixos.agent` (`modules/features/agent.nix`).

## Phase 1: the account (done 2026-12-07)

- GitHub machine user `knechtian` (ID 365181190); Forgejo user `ai`
  (restricted); tailnet policy: bf's devices log in to devil as `bf` and `ai`.
- ai has its own age key and `secrets/ai.sops.yaml` (model keys), zsh as
  login shell, Claude (`~/.config/claude`) and OpenCode (service port 49375;
  bf's service has 49374).
- anti: Rex hosts `devil` and `ai`. Zed: remote project
  `ai@devil:/home/ai/Projects/<repo>`; agents run there as ai.

## Phase 2: ai signs, pushes, per-repo access (done 2026-12-07)

- Keys in `modules/features/ai/*.pub`, private halves and the GitHub and
  Forgejo tokens in `ai.sops.yaml`. GitHub (as `knechtian`): `push.pub` is
  the authentication key, `signing.pub` the signing key.
- Commits of ai are signed and "Verified" by `knechtian`. `tea` reads Forgejo
  as `ai`; nobody pushes there.
- GitHub's SSH host key is in devil's `/etc/ssh/ssh_known_hosts`.
- Push access per repository (bf, nushell): `agent allow <repo>` invites
  `knechtian`; on devil it also accepts as ai and clones the repository to
  `/home/ai/Projects/<repo>`. `agent revoke <repo>` takes the access away;
  ai can also remove itself (`DELETE repos/<owner>/<repo>/collaborators/knechtian`).
- Allowed since 2026-12-07: apex, bfeitknecht, exhib, finma, glob, infra,
  omni, syndicate, thyme.

- Agents on anti stay (bf's keys): one-off work and GUI apps that start a
  local agent. Repository work goes to ai on devil.

## Phase 3: Rex login server (done 2026-12-07)

- devil (`hosts/devil.nix`): `services.rex.loginServer` with Tailscale Serve
  on `https://devil.tailac5960.ts.net:7297`. Accounts `bf` (default) and `ai`,
  both for `tailscale:bfeitknecht@github`. It hands each connection to that
  account's personal server, so the sessions are the same as over SSH.
- anti is user-owned since 2026-12-07 (no `tag:anti`): Serve forwards no
  identity for tagged devices, and devil's userspace tailscaled cannot use a
  `tailnet://` listener. The tailnet policy treats anti like the other
  personal devices (`autogroup:member`, `posture:personal`).
- Rex hosts on anti: `devil` (bf) and `ai`, both through the login server.
  Fallback: `ssh://devil`, `ssh://ai@devil`.

## Phase 4: kubectl for ai (done 2026-12-07)

- infra (`applications/devil/rbac.yaml`, v1.121.1): ServiceAccount `ai` with
  ClusterRole `view` plus `ai-view-cluster` (nodes, PVs, StorageClasses, CRDs,
  Gateway API routes; read only). Its token is in Secret `ai-token` (delete
  the Secret to revoke it). ServiceAccount `ai-admin` has `cluster-admin` and
  no stored token.
- omni: ai has kubectl; `~/.config/kube/config` (sops template) has context
  `view` (default, token in `ai.sops.yaml` under `kube/token`) and `admin`.
- Admin for 8 h: `agent kube admin` (bf, on anti). ai then runs
  `kubectl --context admin ...`.
- The audit log names `system:serviceaccount:devil:ai` or `...:ai-admin`.

## Phase 5: opencode in the browser (done 2026-12-07)

- One server: ai's managed opencode background service on
  127.0.0.1:49375, started at boot by the user unit `opencode-serve`
  (`opencode service start`, linger, `features/agent.nix`). CLI, Zed,
  browser and remote TUIs share it. Exposed via Tailscale Serve on port 443
  (`hosts/devil.nix`): `https://devil.tailac5960.ts.net/` — tailnet only;
  the ACL already allows `tcp:443` to `tag:devil`.
- Browser: `ssh ai@devil opencode pair --url https://devil.tailac5960.ts.net`
  prints a one-time link (5 min); the cookie lasts 30 days.
- Remote TUI (anti): `opencode --server https://devil.tailac5960.ts.net`
  with `OPENCODE_PASSWORD` set to the password bf set with
  `opencode service set password` (stdin over SSH, never in argv on anti).
  A changed password signs every browser out.
- A separate `opencode serve` (the 49376 unit before 2026-12-08) makes a new
  password at each start: do not use it.
- `nh os switch` is bf-only (system, needs root). ai never runs it and has
  no sudo password — by design it has no sudo at all. Agents change the
  flake, push, and bf switches (on devil as bf, or from anti over SSH).
  ai may run `nh home switch` (home only, no root needed).

### Later

- Long-running agents (pi or similar) as services of ai.
- Rootless podman for ai on the ext4 image (`features/kata.nix` makes only bf's
  directory today).

## Catch-up prompt for a new agent session

> Read `docs/SOC.md` in omni (`~/Projects/omni` on anti, or
> `/home/ai/Projects/omni` as ai on devil). Find the first phase or step that is
> not done (check the machines: `ssh ai@devil true`, `rex -S ai ls`,
> `secrets/ai.sops.yaml`, `modules/features/ai/`) and continue there. Do the code; give me the commands for the steps that need
> secrets, logins or web UIs. Do not read secrets (no `sops -d`). Build with
> `nix build .#nixosConfigurations.devil.config.system.build.toplevel` and
> evaluate anti before you say it works. Update `docs/SOC.md` when a phase is done.
