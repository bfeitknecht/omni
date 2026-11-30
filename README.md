# omni

dendritic nix flake for three hosts: a microvm test bed, the macbook via nix-darwin (hostname `anti`), and devil — the nixos basis for the kata pod image on the talos cluster. flake-parts + import-tree, one flake, no shims. use home manager for as much as possible. microvm.nix for testing and developing. put as much as possible in XDG_CONFIG, i.e. i don't want zimfw to go in HOME somewhere but rather it should come from .config/zsh or something. the config generated for nushell from HM should `use` (or import or whatever) a dir .config/nushell/user/ so that i can add custom configuration dynamically at runtime without reswitching HM.

- openvpn (?)
- tailscale (?)

nixos only

- podman (done: features/containers.nix)

## Starship

configured through HM. these settings apply to zsh and nushell.

shell

```
$USER@$HOSTNAME:$PWD        #(x$SHLVL) [ERR] GIT NOW
SYM
```

Zed or Rex (compact)

```
SYM     #(x$SHLVL) [ERR] GIT
```

GIT

```
[git_status]
up_to_date = "="
ahead = ">${count}"
behind = "<${count}"
diverged = ">${ahead_count}<${behind_count}"
untracked = "%${count}"
stashed = "\\$${count}"
conflicted = "!${count}"
modified = "*${count}"
staged = "+${count}"
deleted = "-${count}"
renamed = "~${count}"


[git_state]
rebase = "REBASE"
merge = "MERGE"
revert = "REVERT"
cherry_pick = "CHERRY"
bisect = "BISECT"
am = "AM"
am_or_rebase = "AM/REBASE"
```

## nix

- lix
- nom
- nh
- comma
- nix-search-cli
- direnv, nix-direnv
- nix-tree
- sops-nix
- microvm.nix
- manix
- any-nix-shell -> shell to custom zsh
- nix-du
- nvd

## apps (GUI) darwin only

- zed
- ghostty
- spotify
- whatsapp
- signal
- discord
- orbstack
- utm
- prusaslicer
- obsidian
- audacity
- vorssaint
- proton*

## tools

- nh
- comma
- nom
- any-nix-shell
- lix
- git
- delta
- tea
- glab
- gh
- neovim
- helix
- zsh (zimfw)
- nushell (`use user *`)
- zoxide
- direnv
- rg
- fd
- bat
- eza
- bottom
- television
- uv
- dust
- tlrc
- age
- sops
- lua
- ~deno~
- dysk?
- procs
- sd
- atuin
- lazydocker
- lazygit
- lazysql

## layout

```
flake.nix                 inputs + mkFlake + import-tree, nothing else
.sops.yaml                sops rules; encrypted files carry the .sops. pre-extension
secrets/                  data, not a module — consumed by features/secrets.nix + hosts/devil.nix (system-side sops)
.zed/settings.json        project settings: direnv-loaded devshell env (nil from the devshell), nixfmt on save
modules/                  import-tree root; every .nix here is a flake-parts module, the path means nothing to nix
├── flake/                the flake itself: systems, dev shell, overlay, standalone homes
│   ├── parts.nix         systems
│   ├── devshell.nix      devShells.default (lix-built nil + nixfmt), formatter
│   ├── lix.nix           flake.overlays.lix — binds the nix tool ecosystem to lixPackageSets.stable
│   └── homes.nix         standalone homeConfigurations (bf@host) — derived from the OS hosts, for `nh home switch`
├── system/               the classes: what every host of a kind gets, and the identity
│   ├── user.nix          flake.username
│   ├── linux.nix         flake.modules.nixos.default — hm wiring, lix, zsh gotchas, no channels, podman
│   ├── darwin.nix        flake.modules.darwin.default — hm wiring, imports the macos feature
│   └── home.nix          flake.modules.homeManager.default — imports every home feature, stateVersion
├── features/             one file per feature; a feature sets flake.modules.<class>.<name> for
│   │                     every class it touches (homeManager, nixos, darwin) in the same file
│   ├── shell.nix         zsh (zimfw), nushell (`use user *`), starship, bat as pager, zoxide, direnv, atuin
│   ├── tools.nix         rg fd bat eza bottom television uv carapace yazi lazygit + dust yq tlrc age sops lua
│   ├── theme.nix         ANSI colours only (bat, delta, LS_COLORS, both command lines)
│   ├── git.nix           git delta tea glab gh
│   ├── editor.nix        neovim (nvf); Zed user settings; Zed as plain-text app (darwin)
│   ├── nix.nix           nh comma nom any-nix-shell, nil and nixfmt everywhere, nix.settings
│   ├── gpg.nix           gpg identity (sops) + commit/tag signing
│   ├── ghostty.nix       ghostty (macOS: HM owns the config, the app comes from the cask)
│   ├── ssh.nix           ssh keys (sops), host entries, Tailscale SSH to devil and anti, no agent forwarding
│   ├── rex.nix           Rex CLI everywhere; init.lua lists the other host (ssh://devil or ssh://anti)
│   ├── agents.nix        homeManager.agents (agents.md, model keys) + nixos.agents (sandboxed opencode, Claude Code)
│   ├── agents.md         the agent instructions (CLAUDE.md, AGENTS.md)
│   ├── xdg.nix           tools moved out of ~ (kube, npm, vibe, atuin logs, nix profile links)
│   ├── secrets.nix       sops-nix HM module + age key location
│   ├── containers.nix    nixos.containers: rootless podman, `docker` as its alias, podman-compose
│   ├── apple.nix         darwin.apple: the macOS experience — the menu bar, the Control Center, the Dock, dinky, kindaVim
├── packages/             perSystem packages, `nix build .#<name>`
│   ├── opencode.nix      opencode (x86_64-linux): opencode v2 (npm @opencode/cli; nixpkgs lags)
│   ├── sandbox.nix       sandbox (linux): bubblewrap, no sudo, no keys, no way out to Rex, systemd, tailnet
│   └── wallpaper.nix     wallpaper: the NULL light/dark HEIC from apex brand/ (macOS swaps it with the appearance)
└── hosts/                one file per host: class + features + host facts; calls nixosSystem/darwinSystem
    ├── vm.nix            nixosConfigurations.vm + packages.vm (microvm runner)
    ├── devil.nix         nixosConfigurations.devil + packages.devil (rootfs tarball); nixos.agents
    └── anti.nix          darwinConfigurations.anti; the Homebrew apps
```

## the rice on anti: day to day

dinky tiles every new window; one workspace is one native Space. Right Option
is dinky's modifier — the left one still types the Swiss German characters.
The native menu bar stays: visible on the desktop, hidden only in full screen.

| Keys (right ⌥) | Does                    |
| -------------- | ----------------------- |
| ⌥1–⌥5          | go to the workspace     |
| ⌥⇧1–⌥5         | move the window there   |
| ⌥h ⌥j ⌥k ⌥l   | focus left/down/up/right |
| ⌥⇧h/j/k/l     | move the window there   |
| ⌥f             | fill the workspace (toggle) |
| ⌥⇧f            | float / tile the window |
| ⌥ä             | accordion (the focused container) |
| ⌥ö             | tiles again |
| ⌥- / ⌥=       | shrink / grow the window |
| ⌥ü then esc   | service mode: reload the config |

- A lone window fills its workspace; a new window splits it. dinky's
  `fullscreen` is the fill to use: macOS full screen (green button) puts the
  window on its own Space, outside dinky.
- Four Zed windows, one active: ⌥ä stacks the container as an accordion —
  the focused window fills, the others peek out; ⌥h/⌥l cycles through them.
  ⌥ö returns to side-by-side tiling.
- WhatsApp and Discord float small (their rules run `layout floating` before
  the move); dinky leaves floating windows alone — drag and size them by
  hand. Focus the open one and run `dinky layout floating` once to float it
  now.
- The workspaces, gaps, rules and keys are in `features/apple.nix`; dinky
  reloads the config when the switch retargets the link.
- kindaVim: vim motions in every text field.
- Vorssaint: the menu bar toolkit (volume mixer, system monitor, clipboard
  history, snippets). The app reads `~/.config/vorssaint/settings.plist` at
  every launch and never writes it, so Home Manager can own the file: set
  the settings up in the app, export
  (`/Applications/Vorssaint.app/Contents/MacOS/Vorssaint --export-settings ~/.config/vorssaint/settings.plist`),
  trim the `settings` dictionary to what you want managed (omni is public:
  omit snippets and anything private), then give the file to Home Manager.
- Rex: sessions, tabs, panes over Tailscale (`rex hosts`, `rex new`, the
  agent skill: `rex __internal skill`). Copy on selection: flip it once in
  Rex's Settings > Terminal > Selection — an app setting, not declarable
  (rex.set covers resume rules only in this Rex).
- The wallpaper: the NULL HEIC from apex brand/; install.sh sets it once. To
  re-apply by hand:

  ```sh
  osascript -e 'tell application "System Events" to tell every desktop to set picture to POSIX file "'$(readlink -f ~/Pictures/Wallpapers/NULL.heic)'"'
  ```

## XDG: what stays in ~

Everything that can move lives under `~/.config`, `~/.cache`, `~/.local`
(`features/xdg.nix`). These stay, because the tool has no setting for it
or must find them before any config is read:

| Path                   | Why                                                                     |
| ---------------------- | ----------------------------------------------------------------------- |
| `.ssh`, `.gnupg`       | keys; ssh has no XDG setting, gpg stays by choice                       |
| `.zshenv`              | zsh reads it before `ZDOTDIR` is known; it only sets `ZDOTDIR`          |
| `.hushlogin` (anti)    | `login(1)` looks for it in ~ only                                       |
| `.zed_server` (devil)  | Zed remote puts its server binary there; no setting                     |
| `.agents/skills`       | the shared agent skills directory (Rex skill); no setting               |
| `.orbstack` (anti)     | OrbStack's own state; `.docker` stays too (OrbStack's docker context)   |
| `Library`, `.Trash`    | macOS                                                                   |
| `.nix-profile`, `.nix-defexpr` (anti) | the lix installer owns `/etc/nix/nix.conf`; bf is not trusted |

After a switch, move or delete the old copies by hand: `~/.claude` and
`~/.claude.json` to `~/.config/claude/` (`.claude.json` inside it),
`~/.vibe` to `~/.config/vibe`; delete `~/.kube/cache`, `~/.npm`, `~/.atuin`,
devil's `~/.nix-defexpr` and `~/.nix-profile`, and its stale `~/.terminfo` (devil has
ghostty's terminfo system-wide).

classes contribute one module each to `flake.modules.{nixos,darwin,homeManager}`; hosts compose a class with host facts (the platform string is declared once per host); `homes.nix` derives a standalone home per host, so `nh home switch` works on every machine.

## bootstrap

### macbook (`anti`)

On a fresh Mac, in Terminal.app (the setup assistant done, FileVault on):

```sh
curl -fsSL https://raw.githubusercontent.com/bfeitknecht/omni/master/install.sh | sh -s -- anti
```

`install.sh` checks the machine (macOS, Apple silicon, not root, a known
host, network, FileVault), lists the manual steps, then sets the Mac's names,
installs the Xcode Command Line Tools, Lix (its own installer, with its own
output), asks for the age key (hidden input) if `~/.config/sops/age/keys.txt`
is missing, clones omni to `~/Projects/omni`, trusts the internal CA
(`certs/internal-ca.crt`, System keychain) and runs the first switch with the
nix-darwin that `flake.lock` pins. Each step is skipped when it is done, so a
re-run is safe. `--dry-run` prints the commands without running them.

From then on, from anywhere: `nh darwin switch`.

After the first switch, by hand:

1. Open Ghostty; log out and in once (Finder and trackpad apply then).
2. Tailscale (the open-source tailscaled, no app):
   `sudo tailscale up --ssh --accept-routes --hostname=anti --advertise-tags=tag:anti`,
   open the link. Check `ssh devil hostname`.
3. Clone the repos to `~/Projects/<repo>` (`git@github.com:bfeitknecht/<repo>.git`).
4. infra: `cd talos; topf talosconfig` and `topf kubeconfig | save -f ../kubeconfig`.
5. Check the internal CA: `security verify-cert -c ~/Projects/omni/certs/internal-ca.crt`.
6. atuin logs in from sops at the switch: check `atuin status`.
7. CLI logins: `gh`, `tea` (devil also `glab`). Rex app: add `ssh://bf@devil`.

New machine with a new age key instead of the shared one: `secrets/README.md`.

### vm — the microvm test bed (on a NixOS host, e.g. the orbstack nixos vm)

```nu
git clone https://github.com/bfeitknecht/omni.git ~/Projects/omni
cd ~/Projects/omni
nix run .#vm                    # console autologin; TCG when /dev/kvm is missing
```

The guest shares the host /nix/store read-only with a writable tmpfs overlay,
so inside the vm: clone omni, `nh os switch .#vm`. Iterate on the host,
`nix run .#vm` again. QMP control socket: `/var/tmp/omni-vm.qmp`.

### devil — the kata pod image

```nu
# bootstrap only; day-to-day updates are `nh os switch` from inside the pod.
# x86_64-linux (amd64, rzbl) since 2026-11-23; the arm64 line for the Pi is
# gone. Any linux/amd64 nix builder works; from the Mac, an OrbStack
# `nixos/nix` container builds it (everything else substitutes).
nix build .#devil
cp -L result/tarball/nixos-system-x86_64-linux.tar.xz .private/devil.tar.xz   # result points into the build host's nix store — dereference it
docker import --platform linux/amd64 .private/devil.tar.xz ghcr.io/bfeitknecht/devil:latest   # run where the docker daemon lives (OrbStack: on the mac)
# Stop signal: systemd (PID 1) halts on SIGRTMIN+3 and ignores SIGTERM. Without
# it a pod stop hangs (the preStop exec cannot enter the Kata guest). `docker
# import --change` does not take STOPSIGNAL, so one build step adds it.
"FROM ghcr.io/bfeitknecht/devil:latest\nSTOPSIGNAL SIGRTMIN+3\n" | docker build --platform linux/amd64 -t ghcr.io/bfeitknecht/devil:latest -
docker push ghcr.io/bfeitknecht/devil:latest
```

The image is only the bootstrap (the entrypoint lives in the infra tree's
`applications/devil/deployment.yaml` as `command: ["/init"]`). Inside the
booted pod: clone omni, `nh os switch .#devil` — day-to-day
updates never touch the image. Access is tailnet only, no sshd (since
2026-11-24): **ssh** is Tailscale SSH on devil's own node `devil` (`ssh bf@devil`,
no key: the tailnet policy admits bf's own Macs and phones; Zed remote and ish
use it too) and **Rex** (sessions on the VM's personal Rex server, over the same
Tailscale SSH: `ssh://devil`; no Rex tailnet node since 2026-11-27). anti runs
Tailscale SSH too (`ssh anti`, `ssh://anti`; the open-source tailscaled).
Break-glass: `kubectl exec` into the pod. No browser terminal: the
ghostty-web page was removed 2026-11-20.

## deferred

- starship prompt (spec above) — both shells, two TOML documents under
  `~/.config/starship/`
- openvpn — undecided
