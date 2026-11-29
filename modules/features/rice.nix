{ config, ... }:
let
  user = config.flake.username;
in
{
  # The rice on anti: dinky (tiling on native Spaces), sketchybar (the bar in
  # place of the menu bar), kindaVim (vim motions in every text field), Tuna
  # (the launcher). Monochrome like the terminal: black bar, white text,
  # CommitMono Nerd Font (features/ghostty.nix installs it).
  flake.modules.darwin.rice =
    { lib, pkgs, ... }:
    let
      sketchybar = lib.getExe pkgs.sketchybar;
      dinky = "/opt/homebrew/bin/dinky";
      font = "CommitMono Nerd Font";
      workspaces = 5;
      barHeight = 28;

      # dinky [[rules]]: the app (bundle id, or name for Rex) and its
      # workspace. 1 terminal, 2 editor, 3 browser, 4 free, 5 chat and music.
      appWorkspaces = [
        {
          match = "app-id = 'com.mitchellh.ghostty'";
          workspace = 1;
        }
        {
          match = "app-name = '^Rex$'";
          workspace = 1;
        }
        {
          match = "app-id = 'dev.zed.Zed'";
          workspace = 2;
        }
        {
          match = "app-id = 'com.apple.Safari'";
          workspace = 3;
        }
        {
          match = "app-id = 'org.mozilla.firefox'";
          workspace = 3;
        }
        {
          match = "app-id = 'net.whatsapp.WhatsApp'";
          workspace = 5;
        }
        {
          match = "app-id = 'org.whispersystems.signal-desktop'";
          workspace = 5;
        }
        {
          match = "app-id = 'com.hnc.Discord'";
          workspace = 5;
        }
        {
          match = "app-id = 'com.spotify.client'";
          workspace = 5;
        }
      ];

      # sketchybar items. Each plugin prints one short monospace label.
      set = "${sketchybar} --set \"$NAME\"";
      plugin = name: text: pkgs.writeShellScript "sketchybar-${name}" text;

      # the focused workspace is inverted: black on white, the full bar
      # height; the others white on black
      workspacePlugin = plugin "workspace" ''
        # $WORKSPACE comes with the dinky trigger; on other events ask dinky
        focused="''${WORKSPACE:-$(${dinky} list-workspaces --focused 2>/dev/null)}"
        if [ "''${NAME#workspace.}" = "$focused" ]; then
          ${set} background.drawing=on label.color=0xff000000
        else
          ${set} background.drawing=off label.color=0xffffffff
        fi
      '';
      frontAppPlugin = plugin "front-app" ''
        [ "$SENDER" = front_app_switched ] && ${set} label="$INFO"
      '';
      # 2026-11-29 14:03:07
      clockPlugin = plugin "clock" ''
        ${set} label="$(date '+%Y-%m-%d %H:%M:%S')"
      '';
      batteryPlugin = plugin "battery" ''
        batt="$(pmset -g batt)"
        percent="$(printf '%s' "$batt" | grep -Eo '[0-9]+%' | head -n1)"
        case "$batt" in
          *"AC Power"*) state="+" ;;
          *) state="" ;;
        esac
        ${set} label="bat ''${state}''${percent:-?}"
      '';
      # total CPU use over all cores
      cpuPlugin = plugin "cpu" ''
        cores="$(sysctl -n hw.ncpu)"
        use="$(ps -A -o %cpu= | awk -v c="$cores" '{ s += $1 } END { printf "%d", s / c }')"
        ${set} label="cpu ''${use}%"
      '';
      # used memory as Activity Monitor counts it: app + wired + compressed
      ramPlugin = plugin "ram" ''
        page="$(sysctl -n hw.pagesize)"
        total="$(sysctl -n hw.memsize)"
        used="$(vm_stat | awk -v p="$page" '
          /Anonymous pages/ { a = $3 } /Pages wired down/ { w = $4 }
          /occupied by compressor/ { c = $5 }
          END { printf "%d", (a + w + c) * p }')"
        ${set} label="ram $((used * 100 / total))%"
      '';
      # throughput of the default route's interface since the last run
      netPlugin = plugin "net" ''
        iface="$(route -n get default 2>/dev/null | awk '/interface:/ { print $2 }')"
        [ -n "$iface" ] || { ${set} label="net off"; exit 0; }
        # shellcheck disable=SC2046
        set -- $(netstat -ibn -I "$iface" | awk 'NR == 2 { print $7, $10 }')
        rx="''${1:-0}" tx="''${2:-0}"
        now="$(date +%s)"
        state="''${TMPDIR:-/tmp}/sketchybar-net"
        if read -r prx ptx pnow < "$state" 2>/dev/null && [ "$now" -gt "$pnow" ]; then
          dt=$((now - pnow))
          human() { awk -v b="$1" 'BEGIN { u = "BKMG"; i = 1; while (b >= 1000 && i < 4) { b /= 1000; i++ }; printf "%.0f%s", b, substr(u, i, 1) }'; }
          ${set} label="dn $(human $(((rx - prx) / dt))) up $(human $(((tx - ptx) / dt)))"
        fi
        echo "$rx $tx $now" > "$state"
      '';
      # private address of the default interface, public address (asked
      # at most every 10 min from icanhazip.com)
      ipPlugin = plugin "ip" ''
        iface="$(route -n get default 2>/dev/null | awk '/interface:/ { print $2 }')"
        private="$(ipconfig getifaddr "''${iface:-en0}" 2>/dev/null)"
        cache="''${TMPDIR:-/tmp}/sketchybar-public-ip"
        if [ -z "$(find "$cache" -mmin -10 2>/dev/null)" ]; then
          curl -fsS --max-time 3 https://icanhazip.com > "$cache" 2>/dev/null || : > "$cache"
        fi
        public="$(cat "$cache")"
        ${set} label="''${private:--} ''${public:--}"
      '';
      tailscalePlugin = plugin "tailscale" ''
        state="$(${lib.getExe pkgs.tailscale} status --json 2>/dev/null | ${lib.getExe pkgs.jq} -r .BackendState)"
        case "$state" in
          Running) ${set} label="ts on" ;;
          *) ${set} label="ts off" ;;
        esac
      '';
      volumePlugin = plugin "volume" ''
        [ "$SENDER" = volume_change ] && ${set} label="vol ''${INFO}%"
      '';
    in
    {
      homebrew = {
        taps = [ "mikker/tap" ];
        casks = [
          "mikker/tap/dinky"
          "tuna"
          "kindavim"
        ];
      };

      # dinky: workspaces are numbered Spaces in order; the Spaces must not
      # reorder themselves, and Cmd-Tab must not jump to another Space
      system.defaults.dock.mru-spaces = false;
      system.defaults.NSGlobalDomain.AppleSpacesSwitchOnActivate = false;
      # sketchybar takes the menu bar's place: the menu bar shows only when
      # the pointer touches the top edge
      system.defaults.NSGlobalDomain._HIHideMenuBar = true;
      # the menu bar when it shows: battery in percent, Bluetooth, no Siri
      system.defaults.controlcenter = {
        BatteryShowPercentage = true;
        Bluetooth = true;
      };
      system.defaults.CustomUserPreferences."com.apple.Siri".StatusMenuVisible = false;
      # small window corners (macOS 26 rounds them at about 26 pt): an
      # undocumented AppKit default; apps read it at login
      system.defaults.CustomUserPreferences.NSGlobalDomain.NSConvolutionOverride1 = 4.0;

      services.sketchybar = {
        enable = true;
        config = ''
          ${sketchybar} --bar position=top height=${toString barHeight} \
            color=0xff000000 padding_left=0 padding_right=8 \
            sticky=on topmost=window

          ${sketchybar} --default \
            icon.drawing=off \
            label.font="${font}:Regular:13.0" label.color=0xffffffff \
            label.padding_left=8 label.padding_right=8 \
            background.color=0xffffffff background.corner_radius=0 \
            background.height=${toString barHeight} background.drawing=off

          # left: workspaces (dinky sends dinky_workspace_change, see
          # dinky.toml [hooks]), then the front app
          ${sketchybar} --add event dinky_workspace_change
          for n in $(seq 1 ${toString workspaces}); do
            ${sketchybar} --add item "workspace.$n" left \
              --set "workspace.$n" label="$n" script="${workspacePlugin}" \
                click_script="${dinky} workspace $n" \
              --subscribe "workspace.$n" dinky_workspace_change front_app_switched system_woke
          done
          ${sketchybar} --add item front_app left \
            --set front_app label.padding_left=16 script="${frontAppPlugin}" \
            --subscribe front_app front_app_switched

          # right, from the edge inwards: clock, battery, volume, tailscale,
          # addresses, throughput, ram, cpu
          ${sketchybar} --add item clock right \
            --set clock update_freq=1 script="${clockPlugin}"
          ${sketchybar} --add item battery right \
            --set battery update_freq=120 script="${batteryPlugin}" \
            --subscribe battery power_source_change system_woke
          ${sketchybar} --add item volume right \
            --set volume script="${volumePlugin}" \
            --subscribe volume volume_change
          ${sketchybar} --add item tailscale right \
            --set tailscale update_freq=15 script="${tailscalePlugin}"
          ${sketchybar} --add item ip right \
            --set ip update_freq=60 script="${ipPlugin}" \
            --subscribe ip system_woke
          ${sketchybar} --add item net right \
            --set net update_freq=2 script="${netPlugin}"
          ${sketchybar} --add item ram right \
            --set ram update_freq=5 script="${ramPlugin}"
          ${sketchybar} --add item cpu right \
            --set cpu update_freq=2 script="${cpuPlugin}"

          ${sketchybar} --update
          ${sketchybar} --trigger dinky_workspace_change
        '';
      };

      # dinky's config (it reloads on save). Only keys from dinky's docs:
      # an unknown key makes dinky keep the previous config.
      home-manager.users.${user}.xdg.configFile."dinky/dinky.toml".text = ''
        workspaces = ${toString workspaces}

        # only the right Option key drives dinky; the left one still types
        # the Swiss German characters (@, [, ], {, }, |)
        [modifiers]
        alt = 'right'

        # one app per workspace, edge to edge: a lone window fills it, like
        # full screen, but on dinky's own Spaces
        [gaps]
        inner = 0
        outer = 0

        # room for sketchybar on the built-in display
        [display.main]
        gaps.outer.top = ${toString barHeight}

        [hooks]
        workspace-changed = ['exec-and-forget ${sketchybar} --trigger dinky_workspace_change WORKSPACE=$DINKY_WORKSPACE']
        focus-changed = ['exec-and-forget ${sketchybar} --trigger dinky_workspace_change']
      ''
      + lib.concatMapStrings (r: ''

        [[rules]]
        ${r.match}
        run = 'move-window-to-workspace ${toString r.workspace}'
      '') appWorkspaces;
    };
}
