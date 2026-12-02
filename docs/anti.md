# Daily use and XDG

## the rice on anti: day to day

dinky tiles every new window; one workspace is one native Space. Right Option
is dinky's modifier — the left one still types the Swiss German characters.
The native menu bar stays: visible on the desktop, hidden only in full screen.

| Keys (right ⌥) | Does                              |
| -------------- | --------------------------------- |
| ⌥1–⌥5          | go to the workspace               |
| ⌥⇧1–⌥5         | move the window there             |
| ⌥h ⌥j ⌥k ⌥l    | focus left/down/up/right          |
| ⌥⇧h/j/k/l      | move the window there             |
| ⌥f             | fill the workspace (toggle)       |
| ⌥⇧f            | float / tile the window           |
| ⌥ä             | accordion (the focused container) |
| ⌥ö             | tiles again                       |
| ⌥- / ⌥=        | shrink / grow the window          |
| ⌥ü then esc    | service mode: reload the config   |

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
  history, snippets). `features/vorssaint.nix` owns the settings: the app
  applies them at every launch, so a change in the app lasts until it quits
  (settings not listed there stay in the app). To keep a change, export
  (`/Applications/Vorssaint.app/Contents/MacOS/Vorssaint --export-settings /tmp/vorssaint.plist`)
  and copy the value over; omni is public: no snippets, no device ids.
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

| Path                                  | Why                                                                   |
| ------------------------------------- | --------------------------------------------------------------------- |
| `.ssh`, `.gnupg`                      | keys; ssh has no XDG setting, gpg stays by choice                     |
| `.zshenv`                             | zsh reads it before `ZDOTDIR` is known; it only sets `ZDOTDIR`        |
| `.hushlogin` (anti)                   | `login(1)` looks for it in ~ only                                     |
| `.zed_server` (devil)                 | Zed remote puts its server binary there; no setting                   |
| `.agents/skills`                      | the shared agent skills directory (Rex skill); no setting             |
| `.orbstack` (anti)                    | OrbStack's own state; `.docker` stays too (OrbStack's docker context) |
| `Library`, `.Trash`                   | macOS                                                                 |
| `.nix-profile`, `.nix-defexpr` (anti) | the lix installer owns `/etc/nix/nix.conf`; bf is not trusted         |

After a switch, move or delete the old copies by hand: `~/.vibe` to
`~/.config/vibe`; delete `~/.kube/cache`, `~/.npm`, `~/.atuin`,
devil's `~/.nix-defexpr` and `~/.nix-profile`, and its stale `~/.terminfo` (devil has
ghostty's terminfo system-wide).
