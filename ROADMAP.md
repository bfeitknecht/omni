# Roadmap

Status as of 2026-12-07. omni is the nix lane: one dendritic flake for the MacBook Pro (`anti`, the daily driver), devil (x86_64-linux NixOS VM on VSOS, outside the cluster since 2026-12-16) and a microvm test bed. The cluster side is `infra/ROADMAP.md`.

## Where things stand

- Flake: flake-parts + import-tree, lix overlay, home-manager as the config carrier, sops-nix for secrets. Classes in `modules/system/{linux,darwin,home}.nix`; features in `modules/features/` (one file per feature, for every class it touches): `default` for every host and account, homeManager `user` for bf, `agent` for ai, named ones imported by the hosts; packages in `modules/packages/`; `modules/flake/hosts.nix` builds each host and its standalone home (`nh home switch`) from the same modules.
- Home modules: shell (zsh/zimfw + nushell `use user *`, starship), tools, theme (ANSI only), git (delta, gh, glab, tg), nvim (nvf, also `nix run .#nvim`), zed, languages (shared language servers), nix tooling, gpg, ssh (per-service keys, Tailscale SSH to devil and anti over `tailscale nc`, no agent forwarding), Rex, agents (`agents.md`, model keys from sops), xdg (tools out of ~), ghostty.
- `anti` (darwin): live since 2026-11-25. Dock, empty desktop, no lock screen clock, Finder Quit, hushlogin, Ghostty and Zed riced (2026-11-27). Tailscale is the open-source tailscaled (user-owned, no tag) for its Tailscale SSH server; no app.
- `devil` (NixOS VM on VSOS, `hosts/devil.nix`): Tailscale SSH only (`tag:devil`), Rex login server for bf and ai, the coding agents as the account `ai` (`features/agent.nix`, `docs/ai.md`: its own home, sops file and Rex server; push to the knot with its own key on bf's Tangled profile; kubectl view plus reconcile and restart; no sudo, no access to bf, no way to anti).
- `vm`: the microvm test bed (aarch64-linux on the Mac).

## NOW

- [x] [Software factory](docs/software-factory.md): boot the disposable
      KVM worker on devil and run the infra tests offline from infra.
- [x] Test a supervised controller with one fixed task. Bind the report to
      the input revision. Stop on failure before adding a Pots night run.
- [x] Review the first JSON report and verify infra pin checks in the worker.
- [x] Check that a failed supervised task reports and returns the same nonzero status.
- [x] Use ordinary HTTPS clients with a developer allowlist. Test credential
      substitution with synthetic values. Keep model services off by default.

- [x] **Switch devil and anti** for jq, `agent allow` (clones too) and the new commit rule in `agents.md`. Done 2026-12-17.
- [ ] **todo collection:** every `.private/TODO.md` and `ROADMAP.md` from anti and bf@devil in `ai@devil:~/Projects/todo`, merged into one list.
- [ ] **GitHub sweep:** mark the repos still in use, archive the rest (owner decides, list from `gh repo list`).
- [x] CLI logins (2026-12-03), Rex on the phone, age key backup (infra ROADMAP).

## Plan: AI, forge and keys (2026-12-15)

Decided with bf in a plan session. Source note: `.private/ai.md`. The infra steps (gateway,
backups, knot and spindle, Renovate and Forgejo removal) are in infra `ROADMAP.md`, same
heading. Step numbers are shared.

| Area      | Decision                                                                                                                                                                                                                                           |
| --------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| devil     | Two accounts stay: `bf` (Rex, Linux packages, backup way in) and `ai` (agents).                                                                                                                                                                    |
| Models    | One LiteLLM gateway on the cluster at `litellm.internal` (also from devil). It holds all provider keys. Clients hold one gateway key `clients`. sops in omni holds no provider keys.                                                               |
| Trials    | Claude cancelled. Compare ChatGPT Plus and the Google student offer in supported clients. Track API spend separately.                                                                                                                              |
| Routing   | Now: aliases `fast`, `cheap`, `smart` with fallbacks; Mistral first (cheapest). Later: a classifier, when opencode or LiteLLM ships it.                                                                                                            |
| Agent hub | opencode on `ai@devil` (service 49375). Clients: iPhone, desktop, Zed ACP, Rex, browser.                                                                                                                                                           |
| Forge     | Split (2026-12-17). GitHub primary: apex, exhib, finma, glob, infra, spicky, syndicate, thyme (Renovate, GHCR, Typst releases). Tangled only: cv, omni, personal projects. Own knot `knot.0xbf.ch`, spindle on rzbl, account on own PDS `0xbf.ch`. |
| Remotes   | `origin` = the primary forge. On every push, a GitHub workflow (infra `mirror-knot.yaml`) copies them to the knot. cv and omni: the knot is origin; a spindle workflow (`.tangled/workflows/mirror.yaml`) copies them to GitHub on every push.     |
| GitHub    | Primary for the repos above. Actions: checks, GHCR, Typst releases. impli stays GitHub-only (SHA-1, GPG, stars).                                                                                                                                   |
| Hash      | SHA-1 for now: Nix cannot read SHA-256 repos as flakes (tried and rolled back 2026-12-17). SHA-256 when Nix supports it.                                                                                                                           |
| VCS       | bf uses jj. Agents use git.                                                                                                                                                                                                                        |
| Signing   | Knot-primary repos: SSH PQ keys (`ssh-mldsa44-ed25519`) for `bf` and `ai` on the Tangled profile. GitHub repos: GPG (bf), ai's Ed25519 signing key. impli and mail: GPG.                                                                           |
| Identity  | One account per forge. No machine users: `knechtian` goes away. Commit email `io@0xbf.ch`; ETH and sos repos by jj scope.                                                                                                                          |
| Dropped   | Delta, 9router, Aperture, Forgejo.                                                                                                                                                                                                                 |
| Parked    | Home Assistant. Pots moved to step 8 (task inbox).                                                                                                                                                                                                 |

Facts:

- ai's Mistral key is a Vibe-scope key ("not available for API key with scope
  APIKeyScope.vibe", 2026-12-09, 12-13). Vibe keys work only in Mistral's own apps since
  2026-12-01.
- The same AI keys live in up to three sops files; rotation half done (`.private/rotation.md`).
- `opencode-serve` (`agent.nix`) starts after network.target, not after sops-nix. Moot once no
  key files exist.
- OpenSSH 10.6p2 in pinned nixpkgs makes `mldsa44-ed25519` keys. Tangled accepts them since
  2026-12-07 (knot >= 1.20.2). GitHub hangs on them: keep Ed25519 for GitHub and sos
  (`IdentitiesOnly` per host is set).
- Tangled verifies only SSH signatures. GitHub shows PQ signatures as "Unverified":
  acceptable, the knot is origin. No vigilant mode.
- jj: SHA-256 via `git.object-hash = "sha256"`; clone follows the remote since 0.48;
  signatures in SHA-256 repos fixed in 0.45.1; no annotated tags (use `git tag -s`). Scopes
  match repo paths, not remote URLs.
- GitHub SHA-256 repos: public preview since 2026-12-03, new repos only. A SHA-1 GitHub repo
  cannot take a SHA-256 push.
- Nix (Lix 2.95) cannot read a clean SHA-256 repo as a flake (NixOS/nix#9980): checked 2026-12-17.

**1. Gateway (omni part)** — needs the `clients` key from infra step 1.

- [ ] `opencode.nix`, `aichat.nix`: gateway URL `https://litellm.internal`, the `clients` key from sops.
- [ ] Remove `opencode/*` and `aichat/env` from `secrets.sops.yaml` and `ai.sops.yaml`;
      remove `.private/mistral.sops.yaml`.
- [ ] raymarch quick AI: check if it takes an OpenAI-compatible chat URL.
- [ ] bf: check the remaining trial periods and available clients for ChatGPT and Gemini.
- [ ] Test: one prompt from opencode (anti), opencode (`ai@devil`), aichat; check the
      LiteLLM logs.

**2. Keys and tools**

- [ ] bf: PQ keys for `bf` and `ai` (`ssh-keygen -t mldsa44-ed25519 -C io@0xbf.ch`), `sops set`
      the private halves; public halves in the repo.
- [ ] bf: both keys on the Tangled profile; `io@0xbf.ch` verified on Tangled and GitHub; add
      it as a GPG UID.
- [ ] apex: `0xbf.ch/keys` and `allowed_signers`. Later: sshmux trusts this list instead of
      GitHub keys (test sshpiper with PQ keys first).
- [ ] jj in home packages, jj config (signing scopes: SSH PQ for knot repos, GPG for impli;
      `git.object-hash` per scope), ssh host entry for `knot.0xbf.ch`.
- [ ] git config for `ai` signs with its PQ key.
- [ ] `agents.md`: agents use git; `git tag -s` for release tags.
- [x] anti: check `ssh` comes from Nix, not `/usr/bin/ssh`. Done: `programs.ssh.package` (2026-12-17).

**Move to the knot** (done 2026-12-17). Repos: apex, cv, exhib, finma, glob, infra, omni,
spicky, syndicate, thyme. The knot is `origin`, GitHub is the mirror. All SHA-1, default
branch `main`.

- SHA-256 was tried and rolled back the same day: Nix (Lix 2.95) cannot read a clean
  SHA-256 repo as a flake ("hash ... has wrong length for hash type 'sha1'"; NixOS/nix#9980,
  PR #16997 open). A dirty tree hides it (Nix then reads the files on disk). Try again when
  Nix supports it; new repos stay SHA-1 (`git.nix`, knot `git.object_format = "sha1"`).
- History rewritten once: knechtian became `Basil Feitknecht <io@0xbf.ch>` (also in
  bfeitknecht and cheddar); old signatures dropped; every branch and tag has the same tree
  as before (checked with `git archive --mtime='1970-01-02 00:00:00 +0000'`: a tree
  archive stamps the current time and ignores `--mtime=@0`). GitHub got the new history by
  force-push (bf yes): releases, stars and package access stay.
- apex, exhib and glob pin infra's `publish-image.yaml` to the new hash of the old
  `c56bfc6` (`520227a`).
- knechtian's PRs moved to bf (binwiederhier/ntfy #2323, ntfy-ios #76); old ones closed.
- [x] Knot repos re-created as SHA-1 from GitHub (infra v1.133.0 set the knot to SHA-1);
      ai's clones swapped to SHA-1, local work kept. devil switched (2026-12-17).
- [x] bf: switch anti; delete knechtian. Done 2026-12-17.
- [ ] bf: `io@0xbf.ch` verified on GitHub and Tangled; GitHub "Keep my email private" on,
      "Block command line pushes that expose my email" off; ai's `signing.pub` as signing
      key on both profiles.

**devil on VSOS** (done, status 2026-12-16): devil runs as a plain NixOS VM on VSOS, 4 vCPU,
8 GB RAM, 64 GB SSD. The old Kata devil, its PVC, `devil-old.nix` and `kata.nix` are gone
(infra v1.130.0). bf deleted the GHCR package `devil` (2026-12-16). Runbook:
`docs/devil.md`.

- [ ] restic backup of /home (Garage key in omni sops, bf).

**5. Pilot: glob**

- [x] All 10 repos on the knot (2026-12-17, see "Move to the knot").
- [x] Spindle check (treefmt, build) on a PR. Obsolete: own spindle removed; GitHub repos keep Actions.
- [x] Actions on the mirror: GHCR image and release. Obsolete: GitHub is primary for these repos.

**6. Mirror**

- [x] Mirror (2026-12-17): the workflow `mirror.yaml` in each GitHub-primary repo (reusable
      infra `mirror-knot.yaml`) pushes all branches and tags to the knot on every push. Secret
      `KNOT_SSH_KEY` per repo (mldsa44-ed25519 "io@0xbf.ch github actions mirror"). The timer on devil is gone.
- [x] bf: the "io@0xbf.ch github actions mirror" key on the Tangled profile; all 8 repos mirror (2026-12-17).
- [x] knechtian out of omni (2026-12-17): `agent.nix` GitHub parts, `agent allow` /
      `agent revoke`, `github/token` in `ai.sops.yaml`; ai's `mirror` remotes removed.
- [x] bf: fine-grained token on bf's GitHub account for ai's `gh` (the 8 GitHub-primary repos;
      Contents, Workflows, Actions, Issues, Pull requests read and write), `sops set` as `github/token`
      in `ai.sops.yaml`; switch devil; ai's `signing.pub` as signing key on bf's GitHub
      profile; delete knechtian. Forgejo parts out of omni (2026-12-17).
- [x] cv and omni mirror to GitHub on Tangled's hosted spindle (2026-12-17), secret `GITHUB_DEPLOY_KEY` per repo (deploy keys on GitHub). Own spindle removed (infra v1.135.0): rzbl has user namespaces off.

**7. After the move**

- [x] Renovate on GitHub again: bf installs the Mend app (account deleted 2026-12-17) for
      the GitHub-primary repos.
- [ ] Update `docs/ai.md`, `ROADMAP.md`, `secrets/README.md`, `docs/bootstrap.md`; close
      `.private/rotation.md` items.

**8. Automations and Tangled CLI**

- [ ] Tangled CLI (XRPC, own PDS): `pr open`, `ci status`, `pr merge`.
- [ ] opencode automations on `ai@devil`: dependency updates (`upd`, `nix flake update`,
      build and test, branch, Tangled PR; auto-merge patch and minor when spindle is green;
      majors get a note); task queue
      from `~/Projects/todo`; Typst research brief (gateway `cheap`), compiled, pushed.
- [ ] opencode permissions for `ai`: deny force-push and direct push to main (rules in
      `docs/pots.md`).
- [ ] Agent and AI unification with Pots: one agent hub with a task inbox. It works
      without bf on queued tasks (first: validate infra offline) and reports back. Models through
      the LiteLLM gateway. Design: `docs/pots.md`
      (2026-12-22; open decisions 1 to 6 for bf). Proposal: milestone 1 with opencode
      automations on `ai@devil`, a file queue in the todo repo, LiteLLM key `agent`
      with its own budget, Discord `#pots`, primary forge reviews from `pots/*` branches. The
      Pots software (pi-durable-bot 0.9.7) later, for a chat channel.
  - [ ] infra: LiteLLM virtual key `agent` (budget, rpm).
  - [ ] todo repo on the knot with `inbox/`, `doing/`, `done/`, `blocked/`.
  - [ ] omni: key and Discord `#pots` webhook URL in `ai.sops.yaml`; `permission` block; `pre-push` hook.
  - [ ] After the supervised pilot: one isolated queue run on infra.

**9. Later**

- Classifier routing in the gateway.
- Pots software (pi-durable-bot) as a chat partner for the hub, when bf wants a chat
  channel: own account `pots` or a VM with `tag:pots`, Nix package, no forge keys; it
  drives ai's opencode through the API (`docs/pots.md`).
- Home Assistant, read only first.
- PQ: GitHub and sos SSH keys, HTTPS, Tailscale when PQ types exist.

## NEXT — rice on anti (one piece per `nh darwin switch`)

- [ ] **Keys:** ukulele (layout), hammerspoon (cask). Done: kindaVim, Karabiner (`features/keyboard.nix`).
- [ ] **Look:** dark mode, Liquid Glass (`NSGlassDiffusionSetting`), window animations off, stats (cask) or not. Done: the light/dark NULL wallpaper (`packages/wallpaper.nix`).
- [ ] **Dock:** position, size, hot corners (`wvous-*-corner`).
- [ ] **App Store apps** (`homebrew.masApps`; needs the App Store login).

## LATER

- [ ] **ai account** (`docs/ai.md`): long-running agents (pi or similar) as services of ai; rootless podman for ai.
- [ ] **Make devil nicer** — shell and editor parity inside the VM.
- [ ] **Expose apps/tools from the flake** — `packages`/`apps` outputs (nvim, home) runnable without a host switch.
- [ ] vm stays the nixos iteration loop: stage devil changes in the microvm before the real VM.

## Conventions

- As little global config as possible; per-project overrides (`.zed/settings.json`, direnv) beat global knobs.
- XDG over HOME dotfiles (docs/anti.md: what stays in ~); nushell user config stays runtime-extensible (`use user *`).
- Secrets only via sops-nix; never bake values into the flake.
- Switches via `nh` (`nh darwin switch`, `nh os switch`); lix is the system nix everywhere.
