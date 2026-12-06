# Roadmap

Status as of 2026-11-27. omni is the nix lane: one dendritic flake for the MacBook Pro (`anti`, the daily driver), the devil Kata VM on the talos cluster (x86_64-linux on rzbl) and a microvm test bed. The cluster side is `infra/ROADMAP.md`.

## Where things stand

- Flake: flake-parts + import-tree, lix overlay, home-manager as the config carrier, sops-nix for secrets. Classes in `modules/system/{linux,darwin,home}.nix`; features in `modules/features/` (one file per feature, for every class it touches): `default` for every host and account, homeManager `user` for bf, `agent` for ai, named ones imported by the hosts; packages in `modules/packages/`; `modules/flake/hosts.nix` builds each host and its standalone home (`nh home switch`) from the same modules.
- Home modules: shell (zsh/zimfw + nushell `use user *`, starship), tools, theme (ANSI only), git (delta, tea, gh, glab), nvim (nvf, also `nix run .#nvim`), zed, languages (shared language servers), nix tooling, gpg, ssh (per-service keys, Tailscale SSH to devil and anti over `tailscale nc`, no agent forwarding), Rex, agents (`agents.md`, model keys from sops), xdg (tools out of ~), ghostty.
- `anti` (darwin): live since 2026-11-25. Dock, empty desktop, no lock screen clock, Finder Quit, hushlogin, Ghostty and Zed riced (2026-11-27). Tailscale is the open-source tailscaled (`tag:anti`) for its Tailscale SSH server; no app.
- `devil` (NixOS, Kata VM): Tailscale SSH only (`tag:devil`), Rex server over `ssh://devil` (no Rex tailnet node), the coding agents as the account `ai` (`features/agent.nix`: its own home, sops file and Rex server; no sudo, no access to bf, no way to anti).
- `vm`: the microvm test bed (aarch64-linux on the Mac).

## NOW

- [ ] **CLI logins** by hand: `gh`, `tea`, `glab` on devil; `gh`, `tea` on anti. Tokens are not declarative on purpose.
- [ ] **Rex on the phone:** host `ssh://bf@devil` works; then delete the node `iotar` in the Tailscale admin console.
- [ ] **Back up the age key** (`~/.config/sops/age/keys.txt`) off the Mac (Proton Pass). It decrypts omni and infra.

## NEXT — rice on anti (one piece per `nh darwin switch`)

- [ ] **Keys:** ukulele (layout), hammerspoon (cask). Done: kindaVim, Karabiner (`features/keyboard.nix`).
- [ ] **Look:** dark mode, Liquid Glass (`NSGlassDiffusionSetting`), window animations off, stats (cask) or not. Done: the light/dark NULL wallpaper (`packages/wallpaper.nix`).
- [ ] **Dock:** position, size, hot corners (`wvous-*-corner`).
- [ ] **App Store apps** (`homebrew.masApps`; needs the App Store login).

## LATER

- [ ] **ai account, the rest** — push and signing keys and a GitHub machine user, `agent allow`/`agent revoke` per repo, Rex login server (bf + ai), kubectl as ServiceAccount `ai` (view; admin on demand), later `opencode serve` as a service of ai.
- [ ] **nvim** — later: Neovim 0.13 when released (one line in `nvim.nix`).
- [ ] **Make devil nicer** — shell and editor parity inside the VM.
- [ ] **Expose apps/tools from the flake** — `packages`/`apps` outputs (nvim, home) runnable without a host switch.
- [ ] vm stays the nixos iteration loop: stage devil changes in the microvm before the real VM.

## Conventions

- As little global config as possible; per-project overrides (`.zed/settings.json`, direnv) beat global knobs.
- XDG over HOME dotfiles (docs/anti.md: what stays in ~); nushell user config stays runtime-extensible (`use user *`).
- Secrets only via sops-nix; never bake values into the flake.
- Switches via `nh` (`nh darwin switch`, `nh os switch`); lix is the system nix everywhere.
