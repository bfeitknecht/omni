# Roadmap

Status as of 2026-12-07. omni is the nix lane: one dendritic flake for the MacBook Pro (`anti`, the daily driver), devil (x86_64-linux NixOS VM on VSOS, outside the cluster since 2026-12-16) and a microvm test bed. The cluster side is `infra/ROADMAP.md`.

## Where things stand

- Flake: flake-parts + import-tree, lix overlay, home-manager as the config carrier, sops-nix for secrets. Classes in `modules/system/{linux,darwin,home}.nix`; features in `modules/features/` (one file per feature, for every class it touches): `default` for every host and account, homeManager `user` for bf, `agent` for ai, named ones imported by the hosts; packages in `modules/packages/`; `modules/flake/hosts.nix` builds each host and its standalone home (`nh home switch`) from the same modules.
- Home modules: shell (zsh/zimfw + nushell `use user *`, starship), tools, theme (ANSI only), git (delta, tea, gh, glab), nvim (nvf, also `nix run .#nvim`), zed, languages (shared language servers), nix tooling, gpg, ssh (per-service keys, Tailscale SSH to devil and anti over `tailscale nc`, no agent forwarding), Rex, agents (`agents.md`, model keys from sops), xdg (tools out of ~), ghostty.
- `anti` (darwin): live since 2026-11-25. Dock, empty desktop, no lock screen clock, Finder Quit, hushlogin, Ghostty and Zed riced (2026-11-27). Tailscale is the open-source tailscaled (user-owned, no tag) for its Tailscale SSH server; no app.
- `devil` (NixOS VM on VSOS, `hosts/devil-vsos.nix`): Tailscale SSH only (`tag:devil`), Rex login server for bf and ai, the coding agents as the account `ai` (`features/agent.nix`, `docs/ai.md`: its own home, sops file and Rex server; GitHub machine user `knechtian` with push on the allowed repos; kubectl view plus reconcile and restart; no sudo, no access to bf, no way to anti).
- `vm`: the microvm test bed (aarch64-linux on the Mac).

## NOW

- [ ] **Switch devil and anti** for jq, `agent allow` (clones too) and the new commit rule in `agents.md`.
- [ ] **todo collection:** every `.private/TODO.md` and `ROADMAP.md` from anti and bf@devil in `ai@devil:~/Projects/todo`, merged into one list.
- [ ] **GitHub sweep:** mark the repos still in use, archive the rest (owner decides, list from `gh repo list`).
- [x] CLI logins (2026-12-03), Rex on the phone, age key backup (infra ROADMAP).

## Plan: AI, forge and keys (2026-12-15)

Decided with bf in a plan session. Source note: `.private/ai.md`. The infra steps (gateway,
backups, knot and spindle, Renovate and Forgejo removal) are in infra `ROADMAP.md`, same
heading. Step numbers are shared.

| Area      | Decision                                                                                                                                                                                           |
| --------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| devil     | Two accounts stay: `bf` (Rex, Linux packages, backup way in) and `ai` (agents).                                                                                                                    |
| Models    | One LiteLLM gateway on the cluster at `litellm.internal` (also from devil). It holds all provider keys. Clients hold one gateway key `clients`. sops in omni holds no provider keys.               |
| Claude    | Claude plan through `claude auth login`, on `ai@devil` and on anti. Never through the gateway (OAuth, terms).                                                                                      |
| Routing   | Now: aliases `fast`, `cheap`, `smart` with fallbacks; Mistral first (cheapest). Later: a classifier, when opencode or LiteLLM ships it.                                                            |
| Agent hub | opencode on `ai@devil` (service 49375). Clients: iPhone, desktop, Zed ACP, Rex, browser.                                                                                                           |
| Forge     | Tangled. Own knot `knot.0xbf.ch` (SSH on WAN 22, HTTPS through Traefik), spindle on rzbl. Account on own PDS, handle `0xbf.ch` (done).                                                             |
| Remotes   | `origin` = knot, `mirror` = GitHub. Nightly mirror job as `bf@devil`. `ai` never pushes to GitHub.                                                                                                 |
| GitHub    | Mirror for every repo. GHCR and Typst releases from Actions on the mirror. impli stays GitHub-only (SHA-1, GPG, stars).                                                                            |
| Hash      | SHA-256 for apex, cv, exhib, finma, glob, infra, omni, spicky, syndicate, thyme (bf 2026-12-16: Renovate PRs merged first; GitHub mirrors re-created). bfeitknecht and all other repos stay SHA-1. |
| VCS       | bf uses jj. Agents use git.                                                                                                                                                                        |
| Signing   | Knot repos: SSH PQ keys (`ssh-mldsa44-ed25519`), one for `bf`, one for `ai`, both on the Tangled profile. impli and mail: GPG.                                                                     |
| Identity  | One account per forge. No machine users: `knechtian` and Forgejo user `ai` go away. Commit email `io@0xbf.ch`; ETH and sos repos by jj scope.                                                      |
| Dropped   | Delta, 9router, Aperture, Renovate, Forgejo.                                                                                                                                                       |
| Parked    | Home Assistant. Pots moved to step 8 (task inbox).                                                                                                                                                 |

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
- Nix reads local flakes through libgit2; SHA-256 support there is experimental. Gate: pilot.

**1. Gateway (omni part)** — needs the `clients` key from infra step 1.

- [ ] `opencode.nix`, `aichat.nix`: gateway URL `https://litellm.internal`, the `clients` key from sops.
- [ ] Remove `opencode/*` and `aichat/env` from `secrets.sops.yaml` and `ai.sops.yaml`;
      remove `.private/mistral.sops.yaml`.
- [ ] raymarch quick AI: check if it takes an OpenAI-compatible chat URL.
- [ ] bf: `claude auth status` on `ai@devil` and anti.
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
- [ ] anti: check `ssh` comes from Nix, not `/usr/bin/ssh`.

**Rehash procedure** (approved by bf, 2026-12-16). Repos: apex, cv, exhib, finma, glob,
infra, omni, spicky, syndicate, thyme. bfeitknecht stays SHA-1 (stars). Renovate PRs are
merged (2026-12-16). Order: knot live (done, infra v1.128.x), then per repo:

1. Convert from a fresh mirror of GitHub: `git clone --mirror`, `git init --bare
--object-format=sha256`, `git fast-export --branches --tags --signed-tags=strip
--signed-commits=strip | git fast-import`. Check: same tree at the default branch
   (`git archive <branch>^{tree}` checksum), `git fsck --strict` clean. Tested on glob:
   identical tree, fsck clean; GitHub's `refs/pull/*` and the old signatures do not move.
   Trap: a tree archive stamps the current time, and `--mtime=@0` is ignored. Use
   `--mtime='1970-01-02 00:00:00 +0000'`, else large repos show false differences.
2. Create the repo on tangled.org on `knot.0xbf.ch`, push all branches and tags.
3. bf says yes for this repo: delete the GitHub repo, create it again as SHA-256, push
   (mirror). Before infra, apex, exhib and glob: check that their GHCR packages survive the
   delete (the cluster pulls `ghcr.io/bfeitknecht/infra` and the site images).
4. Local clones: re-clone (`origin` = knot, `mirror` = GitHub).
5. Default branch `main` everywhere: rename `master` to `main` in the converted repo before
   the push (step 2). Set HEAD to `main` on the knot and on the re-created GitHub mirror.
   The re-clones (step 4) get `main`. New repos default to `main` and SHA-256 (git config
   `init.*`, bf and ai, 2026-12-16).

Next: bf creates the 10 repos on tangled.org (`knot.0xbf.ch`). Then the agent converts and
pushes. Each GitHub delete needs one yes from bf per repo.

- [x] Dry run, all 10 repos (2026-12-16): converted from fresh GitHub mirrors, `main`,
      every branch and tag (371 refs) has the same tree, `git fsck --strict` clean.
- [x] Gate (2026-12-17): bf logged ai in to `tg` (`--insecure`: no keyring on devil); the
      agent added ai's push key and made the 10 repos with `tg repo create` (GitHub
      descriptions).
- [x] knechtian's commits in bfeitknecht (6 rewritten) and cheddar (3) now name bf
      (force-push, bf yes 2026-12-17; trees same). typst/packages PRs stay (merged upstream).
- [ ] knechtian's open PRs (binwiederhier/ntfy #2313, ntfy-ios #74): bf opens them again
      from his forks; ai closes the old ones as knechtian with a link; then bf deletes
      knechtian.
- [ ] ai commits as `Basil Feitknecht <io@0xbf.ch>` (`agent.nix`, needs a devil switch).
      bf: `io@0xbf.ch` verified on GitHub and Tangled; GitHub "Keep my email private" on,
      "Block command line pushes that expose my email" off; ai's `signing.pub` as signing
      key on both profiles; delete the GitHub repos by hand, then knechtian.
- [x] On the knot (2026-12-17): all 10 converted again, pushed (branches and tags), HEAD
      `main`, refs equal to the converted repo. knechtian became
      `Basil Feitknecht <io@0xbf.ch>` in the history (bf, 2026-12-17; 423 author,
      committer and tagger lines). Conversion is deterministic: a re-run gives the same
      hashes plus new GitHub commits (used for infra `v1.132.0`).
- [x] Local clones on `ai@devil` (2026-12-17): `.git` swapped for a SHA-256 clone, working
      tree kept (untracked and ignored files untouched; glob drafts and edits kept);
      `origin` = knot, `mirror` = GitHub, `main` tracks `origin/main`. Old `.git` dirs
      backed up in the agent's scratch dir until the GitHub step is done.
- [x] Workflows on `main` (all 9 with workflows; omni `install.sh` URL). apex, exhib and
      glob call infra's `publish-image.yaml` pinned to the SHA-256 hash `58b191ae...` (same
      commit as the old `c56bfc6`). Check on the glob pilot that Actions takes a 64-char
      pin; else pin a tag. infra must be on GitHub before a site publish works.
- [ ] Cutover: GitHub is now behind the knot. Every session and clone (bf@devil, anti)
      must push to the knot only. A commit pushed to GitHub before its re-create is ported
      by a re-run of the conversion.
- [x] Knot host key pinned in omni (`ssh.nix`, system-wide on anti and devil,
      `SHA256:yDjfzAh6...`, confirmed by bf 2026-12-17) and ai's ssh entry for
      `knot.0xbf.ch` (push key). Needs a switch of devil and anti: until then plain
      `git push` from ai's clones fails on the host key.
- [ ] bf: before the first delete, check in each GHCR package's settings that it is
      user-scoped (container packages are; the docs do not say a repo delete removes
      them; ai cannot list bf's packages). After the re-create, give the new repo write
      access in "Manage Actions access", or publish fails.
- GitHub facts for step 3: create with `POST /user/repos` and `hash_algorithm: sha256`
  (check with `GET /repos/{owner}/{repo}/hash-algorithm`). Workflows use only
  `GITHUB_TOKEN`: no Actions secrets to restore (the secrets API shows none). A delete
  loses GitHub releases (apex 32, thyme 13, spicky 4, syndicate 1), issues, PRs (open
  Renovate PRs in apex, exhib, glob, infra) and stars (spicky, thyme).

Order: glob first (pilot), then cv, finma, syndicate, spicky, thyme, exhib, apex, infra,
omni last.

**devil on VSOS** (done, status 2026-12-16): devil runs as a plain NixOS VM on VSOS, 4 vCPU,
8 GB RAM, 64 GB SSD. The old Kata devil, its PVC, `devil-old.nix` and `kata.nix` are gone
(infra v1.130.0). bf deleted the GHCR package `devil` (2026-12-16). Runbook:
`docs/devil-vm.md`.

- [ ] restic backup of /home (Garage key in omni sops, bf).

**5. Pilot: glob** — after infra steps 3 and 4.

- [x] glob on the knot as SHA-256 (convert history; old signatures lost; 2026-12-17).
- [ ] bf says yes: delete the GitHub repo glob, create it again as SHA-256 (API
      `hash_algorithm`), push.
- [ ] Spindle check (treefmt, build) on a PR.
- [ ] Actions on the mirror: GHCR image and release.
- [ ] Mixed formats on one knot: can a SHA-1 repo be created next to SHA-256?
- [ ] Nix: `nix build` in a colocated jj SHA-256 repo; a `github:` and a `git+https` flake
      input to SHA-256 glob.

**6. Nightly mirror**

- [ ] systemd user timer as `bf@devil` with bf's GitHub key: fetch each SHA-256 repo from the
      knot, push branches and tags to `mirror`. Written (2026-12-17, `hosts/devil.nix`,
      `mirror.timer`, every 5 min, public HTTPS fetch); live after the devil switch.
- [ ] Remove `knechtian`: collaborator on all repos, machine user, its keys and tokens in
      `ai.sops.yaml`, the GitHub and Forgejo parts of `agent.nix`, `agent allow` / `agent revoke`.

**7. Move the other repos**

- [ ] The rehash procedure above for the other nine repos, omni last (after `nix build` and
      `nh` switch work from SHA-256). bf says yes for each GitHub delete.
- [ ] GitHub Actions: publish only (GHCR, releases). Checks move to spindle.
- [ ] Update `docs/ai.md`, `ROADMAP.md`, `secrets/README.md`, `docs/bootstrap.md`; close
      `.private/rotation.md` items.

**8. Automations and Tangled CLI**

- [ ] Tangled CLI (XRPC, own PDS): `pr open`, `ci status`, `pr merge`.
- [ ] opencode automations on `ai@devil`: dependency updates (`upd`, `nix flake update`,
      build and test, branch, Tangled PR; auto-merge patch and minor when spindle is green;
      majors get a note); Claude warm-up before the day (starts the 5 h window); task queue
      from `~/Projects/todo`; Typst research brief (gateway `cheap`), compiled, pushed.
- [ ] opencode permissions for `ai`: deny force-push and direct push to main (rules in
      `docs/pots.md`).
- [ ] Agent and AI unification with Pots: one agent hub with a task inbox. It works
      without bf on queued tasks (first: iron out finma) and reports back. Models through
      the LiteLLM gateway. Claude through the plan only. Design: `docs/pots.md`
      (2026-12-16; open decisions 1 to 6 for bf). Proposal: milestone 1 with opencode
      automations on `ai@devil`, a file queue in the todo repo, LiteLLM key `agent`
      with its own budget, ntfy topic `agent`, Tangled PRs from `pots/*` branches. The
      Pots software (pi-durable-bot 0.9.7) later, for a chat channel.
  - [ ] infra: LiteLLM virtual key `agent` (budget, rpm); ntfy token and topic `agent`.
  - [ ] todo repo on the knot with `inbox/`, `doing/`, `done/`, `blocked/`.
  - [ ] omni: key and ntfy token in `ai.sops.yaml`; `permission` block; `pre-push` hook.
  - [ ] Automations as ai: queue run, Claude warm-up. First task: finma.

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
- [ ] **nvim** — later: Neovim 0.13 when released (one line in `nvim.nix`).
- [ ] **Make devil nicer** — shell and editor parity inside the VM.
- [ ] **Expose apps/tools from the flake** — `packages`/`apps` outputs (nvim, home) runnable without a host switch.
- [ ] vm stays the nixos iteration loop: stage devil changes in the microvm before the real VM.

## Conventions

- As little global config as possible; per-project overrides (`.zed/settings.json`, direnv) beat global knobs.
- XDG over HOME dotfiles (docs/anti.md: what stays in ~); nushell user config stays runtime-extensible (`use user *`).
- Secrets only via sops-nix; never bake values into the flake.
- Switches via `nh` (`nh darwin switch`, `nh os switch`); lix is the system nix everywhere.
