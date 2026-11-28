{ config, ... }:
let
  user = config.flake.username;
in
{
  # The rice on anti: dinky (tiling on native Spaces), sketchybar (the bar in
  # place of the menu bar), kindaVim (vim motions in every text field), Tuna
  # (the launcher). Monochrome like the terminal: black bar, white text,
  # CommitMono Nerd Font (features/home/ghostty.nix installs it).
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

      # one item per dinky workspace: the focused one is reversed (white
      # on black becomes black on white); a click switches to it
      workspacePlugin = pkgs.writeShellScript "sketchybar-workspace" ''
        # $NAME is workspace.N; $WORKSPACE comes with the dinky trigger, on
        # other events ask dinky
        focused="''${WORKSPACE:-$(${dinky} list-workspaces --focused 2>/dev/null)}"
        if [ "''${NAME#workspace.}" = "$focused" ]; then
          ${sketchybar} --set "$NAME" background.drawing=on label.color=0xff000000
        else
          ${sketchybar} --set "$NAME" background.drawing=off label.color=0xffffffff
        fi
      '';
      frontAppPlugin = pkgs.writeShellScript "sketchybar-front-app" ''
        [ "$SENDER" = front_app_switched ] && ${sketchybar} --set "$NAME" label="$INFO"
      '';
      clockPlugin = pkgs.writeShellScript "sketchybar-clock" ''
        ${sketchybar} --set "$NAME" label="$(date '+%a %d %b %H:%M')"
      '';
      batteryPlugin = pkgs.writeShellScript "sketchybar-battery" ''
        batt="$(pmset -g batt)"
        percent="$(printf '%s' "$batt" | grep -Eo '[0-9]+%' | head -n1)"
        case "$batt" in
          *"AC Power"*) state="+" ;;
          *) state="" ;;
        esac
        ${sketchybar} --set "$NAME" label="''${state}''${percent:-?}"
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
      # small window corners (macOS 26 rounds them at about 26 pt): an
      # undocumented AppKit default, so apps read it when they start
      system.defaults.CustomUserPreferences.NSGlobalDomain.NSConvolutionOverride1 = 4.0;

      services.sketchybar = {
        enable = true;
        config = ''
          ${sketchybar} --bar position=top height=${toString barHeight} \
            color=0xff000000 padding_left=8 padding_right=8 \
            sticky=on topmost=window

          ${sketchybar} --default \
            icon.drawing=off \
            label.font="${font}:Regular:13.0" label.color=0xffffffff \
            label.padding_left=6 label.padding_right=6 \
            background.color=0xffffffff background.corner_radius=0 \
            background.height=${toString (barHeight - 8)} background.drawing=off

          # dinky sends dinky_workspace_change (see dinky.toml, [hooks])
          ${sketchybar} --add event dinky_workspace_change
          for n in $(seq 1 ${toString workspaces}); do
            ${sketchybar} --add item "workspace.$n" left \
              --set "workspace.$n" label="$n" script="${workspacePlugin}" \
                click_script="${dinky} workspace $n" \
              --subscribe "workspace.$n" dinky_workspace_change front_app_switched
          done

          ${sketchybar} --add item front_app left \
            --set front_app label.padding_left=14 script="${frontAppPlugin}" \
            --subscribe front_app front_app_switched

          ${sketchybar} --add item clock right \
            --set clock update_freq=30 script="${clockPlugin}"
          ${sketchybar} --add item battery right \
            --set battery update_freq=120 script="${batteryPlugin}" \
            --subscribe battery power_source_change system_woke

          ${sketchybar} --update
        '';
      };

      # dinky's config (it reloads on save). Only keys from dinky's docs:
      # an unknown key makes dinky keep the previous config.
      home-manager.users.${user}.xdg.configFile."dinky/dinky.toml".text = ''
        workspaces = ${toString workspaces}

        # only the left Option key drives dinky; the right one still types
        # the Swiss German characters (@, [, ], {, }, |)
        [modifiers]
        alt = 'left'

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
