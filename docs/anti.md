# anti: daily use and XDG

## Windows and apps

dinky tiles every new window. One workspace is one native Space. Right Option
is dinky's modifier. Left Option still types the Swiss German characters.
The native menu bar shows on the desktop and hides in full screen.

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
- The workspaces, gaps, rules and keys are in [apple.nix](../modules/features/apple.nix); dinky
  reloads the config when the switch retargets the link.
- Hex: hold Fn (Globe) to dictate. Hex shows a live preview as you speak.
  Release Fn to paste the final text. Right Option
  stays free for dinky. The microphone opens only while you hold Fn, so
  wait a moment before you speak. Restart macOS after the first switch to disable
  the system Globe action.
  Hex has no Dock or menu bar icon: open Hex from Spotlight for its settings.
- JUMP: press ⌘⇧Space in the active window. Type a label to click or press
  Esc to cancel. Apps keep ⌘⇧F and ⌘⇧J. On macOS 26 or later, open JUMP
  once. If macOS blocks it, select Privacy & Security > Open Anyway.
  Allow Accessibility and enable Launch at Login in JUMP.
- Use kindaVim for text after JUMP selects a field. Return to Insert mode
  before typing JUMP labels. Exclude Zed, Rex and Ghostty in kindaVim
  so Zed and Neovim handle their own Vim keys.
- Vorssaint: the menu bar toolkit (volume mixer, system monitor, clipboard
  history). [vorssaint.nix](../modules/features/vorssaint.nix) owns the settings. The app
  applies them at every launch, so a change in the app lasts until it quits.
  Settings that the file does not list stay in the app. To keep a change,
  export the settings
  (`/Applications/Vorssaint.app/Contents/MacOS/Vorssaint --export-settings /tmp/vorssaint.plist`)
  and copy the value to the file. omni is public: no snippets, no device ids.
- [Rex](ai.md#access-from-anti): sessions, tabs and panes over Tailscale
  (`rex hosts`, `rex new`). Turn on copy on selection once in
  Settings > Terminal > Selection. Nix cannot set it: `rex.set` covers only
  the resume rules.
- The wallpaper: the NULL HEIC from apex `brand/`. install.sh sets it once.
  To set it again by hand:

  ```sh
  osascript -e 'tell application "System Events" to tell every desktop to set picture to POSIX file "'$(readlink -f ~/Pictures/Wallpapers/NULL.heic)'"'
  ```

## XDG: what stays in ~

Everything that can move lives under `~/.config`, `~/.cache`, `~/.local`
([xdg.nix](../modules/features/xdg.nix)). These stay, because the tool has no setting for it
or must find them before any config is read:

| Path                                  | Why                                                                   |
| ------------------------------------- | --------------------------------------------------------------------- |
| `.ssh`, `.gnupg`                      | keys; ssh has no XDG setting, gpg stays by choice                     |
| `.zshenv`                             | zsh reads it before `ZDOTDIR` is known; it only sets `ZDOTDIR`        |
| `.hushlogin` (anti)                   | `login(1)` looks for it in ~ only                                     |
| `.zed_server` (devil)                 | Zed remote puts its server binary there; no setting                   |
| `.terminfo` (anti)                    | xterm-rex for macOS ncurses (hashed layout); Linux uses TERMINFO_DIRS |
| `.agents/skills`                      | the shared agent skills directory (Rex skill); no setting             |
| `.orbstack` (anti)                    | OrbStack's own state; `.docker` stays too (OrbStack's docker context) |
| `Library`, `.Trash`                   | macOS                                                                 |
| `.nix-profile`, `.nix-defexpr` (anti) | the lix installer owns `/etc/nix/nix.conf`; bf is not trusted         |
