# Agents on devil

Use `ai@devil` for repository work. Each account has its own home, [secrets](../secrets/README.md)
and Rex server. `ai` has no sudo access. It cannot read `/home/bf` or
connect to anti. On anti, local agents use bf's credentials.

The [agent module](../modules/features/agent.nix) runs `earlyoom`. When less
than 10% of the memory is free, it stops the largest process. See
`journalctl -u earlyoom`. Run large builds and evaluations one at a time.
Only bf activates changes.

OpenCode logs its commands in [atuin](../modules/features/atuin.nix). On devil
they stay in a local database of `ai`, because `ai` has no key for the history
of bf. Show them with
`with-env { ATUIN_SESSION: (atuin uuid) } { atuin search --author opencode -- '' }`.

Run `agent history` in Nushell as `bf@devil` to import commands from retained
OpenCode sessions. This includes calls that Claude made through OpenCode.
The command skips failed and background calls. It adds each new command once
with the `opencode` author and applies the Atuin filters of `bf`. Atuin records
the import time and directory. It then syncs the history of `bf`. Run the
command again to import later sessions. `ai` has no access to that history.

## Access from anti

Keep anti on the tailnet as a user device. Tagged devices do not supply
the user identity that [Rex](../modules/features/rex.nix) needs.

| Account  | Rex               | SSH fallback   |
| -------- | ----------------- | -------------- |
| Personal | `rex -S devil ls` | `ssh bf@devil` |
| Agent    | `rex -S ai ls`    | `ssh ai@devil` |

If both fail, use the [serial console](devil.md).

## OpenCode

The `opencode-serve` user unit starts the managed server on `127.0.0.1:49375`.
[Tailscale Serve](../modules/hosts/devil.nix) forwards HTTPS on port 443.
Use the managed server to share sessions. A separate `opencode serve`
generates a new password.

- Browser: run `agent pair` on anti. Open the link within five minutes.
  The cookie lasts 30 days.
- Remote terminal: set `OPENCODE_PASSWORD` and run
  `opencode --server https://devil.tailac5960.ts.net`.
- To replace the password, use `opencode service set password` as `ai`.
  Supply it on standard input. This signs out all browsers.

## Forges

Push only to `origin`. Check `git remote -v` before the first push.

| Primary                                                                         | Mirror                                   |
| ------------------------------------------------------------------------------- | ---------------------------------------- |
| Tangled (`knot.0xbf.ch`): cv, omni and personal projects                        | Spindle copies cv and omni to GitHub.    |
| GitHub: apex, exhib, finma, glob, infra, polyphony, spicky, syndicate and thyme | GitHub Actions copies these to the knot. |

The SSH push key on bf's profiles grants account-wide Git access.
The separate signing key signs commits and tags. The fine-grained
GitHub token limits `gh` API access only. `agent allow` is obsolete.

## Cluster access

The default `view` context only reads the cluster and queries Prometheus.
For a change, select a context. `kubectl` and `kn` print an authentik link.
Open it in any browser, sign in as `bf` and approve. The link works for 10 minutes.

| Context  | Rights                                   | Time    |
| -------- | ---------------------------------------- | ------- |
| `deploy` | read the cluster, create or update whims | 8 hours |
| `admin`  | everything                               | 1 hour  |

```sh
kn --context deploy service update polyphony --image ghcr.io/bfeitknecht/polyphony:v0.1.0
kubectl --context admin -n glob rollout restart deployment glob
```

Every process of `ai` can use an approved login until it expires.
Approve only a link that you asked for. Keep both contexts out of unattended jobs.
An agent starts the command in the background and gives bf the link.

- To revoke the default token, remove the `ai-token` Secret in the
  `devil` namespace in infra.
- To end a login early on devil, delete `~/.cache/kube/login` of `ai`.
- If authentik is down, use the infra kubeconfig on anti.
- After a rotation of the Kubernetes CA, replace `modules/features/ai/kube-ca.crt`.
- The audit log identifies `system:serviceaccount:devil:ai` or
  `authentik:bf`.
