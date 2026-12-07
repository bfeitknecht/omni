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

## Phase 1: the account (code done, not yet switched)

Do the steps in this order. Commands are nushell.

1. **GitHub machine user** (private browser window):
   1. github.com/signup. Username `knechtian`. Email: a plus address of
      your own mail (each account needs its own address).
   2. Settings → Password and authentication → 2FA (TOTP in Proton Pass, recovery
      codes in Proton Pass).
   3. Profile: name `ai`, bio `Machine account of @bfeitknecht`.
   4. Settings → Emails → "Keep my email addresses private". Note the address
      `<id>+knechtian@users.noreply.github.com` (phase 2: ai's `user.email`).
   5. Settings → Developer settings → Personal access tokens → Tokens (classic):
      scopes `repo`, `workflow`, `read:org`; expiry 90 days. Keep it in Proton Pass
      (phase 2 puts it into `ai.sops.yaml`).
2. **Forgejo user** (done 2026-12-07): `ai`, restricted, created with
   `forgejo admin user create` over `kubectl exec` (Forgejo is SSO only, the web
   admin is bf through authentik). Its token is in Proton Pass.
3. **infra: tailnet policy.** Your devices and anti may log in to devil as `bf`
   and `ai`. devil reaches anti no more (no grant, no SSH rule). Update the tests.
4. **devil: commit, push, switch** (in `~/.config/omni`):

   ```nu
   git add -A
   git commit -m "ai: agents as their own account on devil; homeManager default/user/opencode/agent; sandbox removed"
   git push origin master
   nh os switch
   ```

   bf on devil has no opencode after this. Agent sessions on devil run as `ai`.

5. **devil: ai's age key**

   ```nu
   sudo -iu ai mkdir -p /home/ai/.config/sops/age
   sudo -iu ai age-keygen -o /home/ai/.config/sops/age/keys.txt
   ```

6. **devil: ai.sops.yaml with the model keys.** Puts ai's public key into
   `.sops.yaml` and copies the three model keys from your file:

   ```nu
   let ai = (sudo -iu ai age-keygen -y /home/ai/.config/sops/age/keys.txt | str trim)
   open --raw .sops.yaml | str replace AI_AGE_PUBKEY $ai | save -f .sops.yaml
   let keys = ([anthropic mistral openrouter] | each {|p| {$p: (sops decrypt --extract $'["opencode"]["($p)"]' secrets/secrets.sops.yaml)} } | into record)
   {opencode: $keys} | to yaml | sops encrypt --filename-override secrets/ai.sops.yaml --input-type yaml --output-type yaml /dev/stdin | save secrets/ai.sops.yaml
   git add .sops.yaml secrets/ai.sops.yaml
   git commit -m "secrets: ai.sops.yaml with ai's model keys"
   git push origin master
   nh os switch
   ```

   Check: `sudo -iu ai cat /home/ai/.config/opencode/opencode.json` lists
   `anthropic`, `mistral` and `openrouter`.

7. **devil: Claude plan for ai**

   ```nu
   sudo -iu ai claude auth login
   sudo -iu ai opencode auth login claude-agent
   ```

8. **devil: first repo for ai**

   ```nu
   sudo -iu ai git clone https://github.com/bfeitknecht/omni.git /home/ai/Projects/omni
   ```

9. **anti: pull, switch, connect**

   ```nu
   cd ~/Projects/omni
   git pull
   nh darwin switch
   rex -S ai ls
   ```

   Zed: remote project `ai@devil:/home/ai/Projects/omni`; the agent panel runs
   opencode as ai.

## Phase 2: ai signs, pushes, per-repo access

Status: code prepared in `modules/features/agent.nix` (see 2.2) and built
with dummy keys. It turns on when `modules/features/ai/signing.pub` exists.
`knechtian` has the GitHub ID 365181190 (in `agent.nix`).

### 2.1 You: keys and tokens (devil, as bf, in `~/.config/omni`)

Needs: phase 1 done (`secrets/ai.sops.yaml` exists), the GitHub token of
`knechtian`, the Forgejo token of `ai` (Proton Pass).

```nu
let d = (mktemp -d)
ssh-keygen -q -t ed25519 -N "" -C "ai@devil push" -f $"($d)/push"
ssh-keygen -q -t ed25519 -N "" -C "ai@devil signing" -f $"($d)/signing"
for k in [push signing] {
  open --raw $"($d)/($k)" | to json | sops set --value-stdin secrets/ai.sops.yaml $'["ssh"]["($k)"]'
}
input -s "GitHub token (knechtian): " | to json | sops set --value-stdin secrets/ai.sops.yaml '["github"]["token"]'
input -s "Forgejo token (ai): " | to json | sops set --value-stdin secrets/ai.sops.yaml '["forgejo"]["token"]'
mkdir modules/features/ai
cp $"($d)/push.pub" $"($d)/signing.pub" modules/features/ai/
rm -r $d
open --raw modules/features/ai/push.pub
open --raw modules/features/ai/signing.pub
```

The public keys live in the repo (`modules/features/ai/*.pub`): they are not
secret, and their presence turns on the phase 2 config.

### 2.2 Code (prepared)

- `agent.nix`, active once `ai/signing.pub` exists: sops secrets `ssh/push`,
  `ssh/signing`; SSH host `github.com` with the push key; git
  identity `knechtian` + noreply address; SSH commit signing
  (`gpg.format = ssh`, `commit.gpgsign`, allowed signers); gh and tea logins
  from the tokens (sops templates, no token in env vars; tea reads only:
  Forgejo mirrors GitHub, nobody pushes there).
- `agent allow <repo>` / `agent revoke <repo>` (nushell, bf): add or remove
  `knechtian` as collaborator with push rights (GitHub only).
  `agent allow` on devil also accepts the GitHub invitation as ai.

### 2.3 You: forges

- GitHub, logged in as `knechtian`: Settings → SSH and GPG keys → `push.pub` as
  **Authentication key**, `signing.pub` as **Signing key**.
- Forgejo: nothing. ai cannot log in to the web (SSO only) and does not push
  there.

### 2.4 You: commit, switch, allow a repo, check

```nu
git add modules/features/ai secrets/ai.sops.yaml
git commit -m "ai: push and signing keys, gh and tea logins"
git push origin master
nh os switch
agent allow omni
sudo -iu ai git -C /home/ai/Projects/omni remote set-url origin git@github.com:bfeitknecht/omni.git
```

Check as ai (Zed remote `ai@devil` or `sudo -iu ai`): commit something on a
branch, `git log --show-signature -1`, `git push -u origin <branch>`; GitHub
shows "Verified" by `knechtian`.

### 2.5 Agents on anti (decided: they stay)

Repository work goes to ai on devil. anti keeps opencode, claude and vibe as
bf: for one-off work and for GUI apps that start a local agent (SolidCraft's
Agent chat, Zed in a local project). These run on anti's hardware, with a short
feedback loop. They have bf's keys, so use them interactively, not unattended.

## Phase 3: Rex login server

The NixOS module of the Rex flake has `services.rex.loginServer` (`accounts`,
`principals`). One root service; accounts `bf` (your Tailscale login,
`peer:<bf uid>`) and `ai` (your Tailscale login, `peer:<ai uid>`). Your
devices pick the account; ai sees only its own sessions. Check before the switch
that bf's sessions survive (bf's personal server becomes the login server's bf
server). Docs: superlogical.com/rex/docs (Server Modes, Login Server).

## Phase 4: kubectl for ai (infra + omni)

- infra: ServiceAccount `ai` with ClusterRole `view` (a long-lived token,
  revocable by deleting its Secret); ServiceAccount `ai-admin` bound to
  `cluster-admin`, tokens only on demand.
- omni: kubectl for ai; kubeconfig from `ai.sops.yaml` (view token);
  `agent kube admin` for bf on devil: `kubectl create token ai-admin --duration 8h`
  and hand it to ai (`sudo -iu ai`).
- The audit log names `ai`.

## Phase 5: later

- `opencode serve` as a systemd user service of ai (linger); Zed, the browser or
  the phone reach it over the tailnet (Tailscale Serve, policy entry).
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
