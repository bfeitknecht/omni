# Roadmap

Status as of 2026-12-07. omni is the nix lane: one dendritic flake for the MacBook Pro (`anti`, the daily driver), the devil Kata VM on the talos cluster (x86_64-linux on rzbl) and a microvm test bed. The cluster side is `infra/ROADMAP.md`.

## Where things stand

- Flake: flake-parts + import-tree, lix overlay, home-manager as the config carrier, sops-nix for secrets. Classes in `modules/system/{linux,darwin,home}.nix`; features in `modules/features/` (one file per feature, for every class it touches): `default` for every host and account, homeManager `user` for bf, `agent` for ai, named ones imported by the hosts; packages in `modules/packages/`; `modules/flake/hosts.nix` builds each host and its standalone home (`nh home switch`) from the same modules.
- Home modules: shell (zsh/zimfw + nushell `use user *`, starship), tools, theme (ANSI only), git (delta, tea, gh, glab), nvim (nvf, also `nix run .#nvim`), zed, languages (shared language servers), nix tooling, gpg, ssh (per-service keys, Tailscale SSH to devil and anti over `tailscale nc`, no agent forwarding), Rex, agents (`agents.md`, model keys from sops), xdg (tools out of ~), ghostty.
- `anti` (darwin): live since 2026-11-25. Dock, empty desktop, no lock screen clock, Finder Quit, hushlogin, Ghostty and Zed riced (2026-11-27). Tailscale is the open-source tailscaled (user-owned, no tag) for its Tailscale SSH server; no app.
- `devil` (NixOS, Kata VM): Tailscale SSH only (`tag:devil`), Rex login server for bf and ai, the coding agents as the account `ai` (`features/agent.nix`, `docs/ai.md`: its own home, sops file and Rex server; GitHub machine user `knechtian` with push on the allowed repos; kubectl view plus reconcile and restart; no sudo, no access to bf, no way to anti).
- `vm`: the microvm test bed (aarch64-linux on the Mac).

## NOW

- [ ] **Switch devil and anti** for jq, `agent allow` (clones too) and the new commit rule in `agents.md`.
- [ ] **todo collection:** every `.private/TODO.md` and `ROADMAP.md` from anti and bf@devil in `ai@devil:~/Projects/todo`, merged into one list.
- [ ] **GitHub sweep:** mark the repos still in use, archive the rest (owner decides, list from `gh repo list`).
- [x] CLI logins (2026-12-03), Rex on the phone, age key backup (infra ROADMAP).

## NEXT — rice on anti (one piece per `nh darwin switch`)

- [ ] **Keys:** ukulele (layout), hammerspoon (cask). Done: kindaVim, Karabiner (`features/keyboard.nix`).
- [ ] **Look:** dark mode, Liquid Glass (`NSGlassDiffusionSetting`), window animations off, stats (cask) or not. Done: the light/dark NULL wallpaper (`packages/wallpaper.nix`).
- [ ] **Dock:** position, size, hot corners (`wvous-*-corner`).
- [ ] **App Store apps** (`homebrew.masApps`; needs the App Store login).

## LATER

- [ ] **ai account** (`docs/ai.md`): long-running agents (pi or similar) as services of ai; rootless podman for ai on the ext4 image (`features/kata.nix` makes only bf's directory today).
- [ ] **nvim** — later: Neovim 0.13 when released (one line in `nvim.nix`).
- [ ] **Make devil nicer** — shell and editor parity inside the VM.
- [ ] **Expose apps/tools from the flake** — `packages`/`apps` outputs (nvim, home) runnable without a host switch.
- [ ] vm stays the nixos iteration loop: stage devil changes in the microvm before the real VM.

## Conventions

- As little global config as possible; per-project overrides (`.zed/settings.json`, direnv) beat global knobs.
- XDG over HOME dotfiles (docs/anti.md: what stays in ~); nushell user config stays runtime-extensible (`use user *`).
- Secrets only via sops-nix; never bake values into the flake.
- Switches via `nh` (`nh darwin switch`, `nh os switch`); lix is the system nix everywhere.
