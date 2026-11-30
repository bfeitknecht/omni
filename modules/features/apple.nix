{ inputs, config, ... }:
let
  user = config.flake.username;
in
{
  # The macOS experience: the native menu bar, the Control Center, the
  # Dock, the window manager (dinky) and kindaVim. The apps are the host's
  # (hosts/anti.nix's Homebrew block).
  flake.modules.darwin.apple =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      dinky = "/opt/homebrew/bin/dinky";
      workspaces = 5;

      # dinky [[rules]]: the app (bundle id, or name for Rex) and its
      # workspace. 1 terminal, 2 editor, 3 browser, 4 free, 5 chat and
      # music.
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
          float = true;
        }
        {
          match = "app-id = 'org.whispersystems.signal-desktop'";
          workspace = 5;
        }
        {
          match = "app-id = 'com.hnc.Discord'";
          workspace = 5;
          float = true;
        }
        {
          match = "app-id = 'com.spotify.client'";
          workspace = 5;
        }
      ];
    in
    {
      # sudo with Touch ID (also inside tmux and zellij: reattach)
      security.pam.services.sudo_local = {
        touchIdAuth = true;
        reattach = true;
      };

      system.defaults = {
        # The Dock: hidden when not in use, and only these apps in this
        # order. macOS adds Finder first and Trash last; no folders, no
        # recent apps. Big tiles, no magnification.
        dock = {
          autohide = true;
          show-recents = false;
          tilesize = 128;
          persistent-apps = [
            "/System/Applications/System Settings.app"
            "/Applications/Ghostty.app"
            "/Applications/Rex.app"
            "/Applications/Zed.app"
            "/Applications/Spotify.app"
            "/System/Volumes/Preboot/Cryptexes/App/System/Applications/Safari.app"
          ];
          persistent-others = [ ];
          # workspaces are numbered Spaces in order: the Spaces must not
          # reorder themselves, and Cmd-Tab must not jump to another Space
          mru-spaces = false;
        };

        # An empty desktop: no icons, no widgets, and a click on the
        # wallpaper does not move the windows away. Tiled windows keep
        # their margins so dinky's border ring is not clipped.
        WindowManager = {
          StandardHideDesktopIcons = true;
          HideDesktop = true;
          StandardHideWidgets = true;
          StageManagerHideWidgets = true;
          EnableStandardClickToShowDesktop = false;
          EnableTiledWindowMargins = true;
        };

        # The lock screen without the large clock. Not verified on macOS 26
        # (the key is from Sonoma). If the clock stays: System Settings >
        # Wallpaper > Clock Appearance > Show large clock: Never.
        CustomSystemPreferences."/Library/Preferences/com.apple.loginwindow".UsesLargeDateTime = false;

        finder = {
          # Finder > Quit (Cmd-Q): a quit Finder leaves Cmd-Tab and the Dock
          # dot. Read at Finder start: after the first switch, log out once.
          QuitMenuItem = true;
          CreateDesktop = false; # Finder draws no desktop (no icons)
          ShowPathbar = true;
          FXDefaultSearchScope = "SCcf"; # search the current folder
          FXEnableExtensionChangeWarning = false;
          NewWindowTarget = "Home";
        };

        screencapture = {
          target = "clipboard";
          disable-shadow = true;
          include-date = true;
          show-thumbnail = false;
          location = "/Users/${user}/Pictures/Screenshots";
        };

        trackpad = {
          Clicking = true; # tap to click
          TrackpadRightClick = true;
        };

        NSGlobalDomain = {
          AppleShowAllExtensions = true;
          # typing: no autocorrect, no smart capitals, no double-space period
          NSAutomaticCapitalizationEnabled = false;
          NSAutomaticSpellingCorrectionEnabled = false;
          NSAutomaticPeriodSubstitutionEnabled = false;
          NSAutomaticInlinePredictionEnabled = false;
          # Cmd-Tab and Dock clicks switch Spaces the fast way (dinky's
          # follow-app-activation needs this off)
          AppleSpacesSwitchOnActivate = false;
          # the native menu bar: visible on the desktop, hidden only in
          # full screen ("In Full Screen Only", the macOS default; pinned
          # so a switch does not re-hide it)
          _HIHideMenuBar = false;
        };
      };

      # the menu bar, as specced: wifi, bluetooth and battery always; focus,
      # screen mirroring, display, sound and timer only when active; the
      # rest hidden. 2 = show, 18 = show when active, 24 = hide.
      system.defaults.CustomUserPreferences."com.apple.controlcenter" = {
        "modules.wifi" = 2;
        "modules.bluetooth" = 2;
        "modules.battery" = 2;
        "modules.focus" = 18;
        "modules.screenmirroring" = 18;
        "modules.display" = 18;
        "modules.sound" = 18;
        "modules.timer" = 18;
        "modules.siri" = 24;
        "modules.airdrop" = 24;
        "modules.nowplaying" = 24;
        "modules.fastuserswitching" = 24;
        "modules.textinput" = 24;
        "modules.timemachine" = 24;
        "modules.keyboardbrightness" = 24;
        "modules.weather" = 24;
      };
      # no double-click action on the window title bar
      system.defaults.CustomUserPreferences.NSGlobalDomain.AppleActionOnDoubleClick = "None";
      system.defaults.CustomUserPreferences.NSGlobalDomain.AppleMiniaturizeOnDoubleClick = 0;
      system.defaults.CustomUserPreferences."com.apple.Siri".StatusMenuVisible = false;
      # small window corners (macOS 26 rounds them at about 26 pt): an
      # undocumented AppKit default; apps read it at login
      system.defaults.CustomUserPreferences.NSGlobalDomain.NSConvolutionOverride1 = 4.0;

      # GUI apps (Zed and its agent servers, the Claude app) start from
      # launchd, not from a shell: give them the XDG locations of
      # features/xdg.nix and agents.nix too.
      launchd.user.envVariables = lib.getAttrs [
        "CLAUDE_CONFIG_DIR"
        "VIBE_HOME"
        "KUBECONFIG"
        "KUBECACHEDIR"
        "NPM_CONFIG_CACHE"
        "NPM_CONFIG_USERCONFIG"
      ] config.home-manager.users.${user}.home.sessionVariables;

      home-manager.users.${user} = {
        # The NULL wallpaper from apex brand/ (wallpaper.typ): one light/dark
        # HEIC (packages/wallpaper.nix), so macOS swaps it with the
        # appearance. install.sh sets it once (macOS has no plain setting
        # for it).
        home.file = {
          "Pictures/Wallpapers/NULL.heic".source =
            inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.wallpaper;
          "Pictures/Screenshots/.keep".text = "";
          # no "Last login: ..." line when a terminal opens (login(1) reads it)
          ".hushlogin".text = "";
        };

        # dinky's config (it reloads on save). Only keys from dinky's docs:
        # an unknown key makes dinky keep the previous config.
        xdg.configFile."dinky/dinky.toml".text = ''
          #:schema https://dinky.rodeo/schemas/dinky.json
          workspaces = ${toString workspaces}

          # only the right Option key drives dinky; the left one still types
          # the Swiss German characters (@, [, ], {, }, |)
          [modifiers]
          alt = 'right'

          # one app per workspace: a lone window fills the workspace, with a
          # little air so dinky's window borders don't clip at the screen
          # edges or hide behind the notch
          [gaps]
          inner = 0
          outer = 6

          # the border ring draws over the window (click-through): the
          # focused window gets a red ring that reads on light and dark;
          # the background windows' ring is fully transparent (invisible)
          [borders]
          order = 'above'
          active-color = '#ff0000'
          inactive-color = '#808080'
        ''
        + lib.concatMapStrings (r: ''

          [[rules]]
          ${r.match}
          run = ${
            if (r.float or false) then
              "['layout floating', 'move-window-to-workspace ${toString r.workspace}']"
            else
              "'move-window-to-workspace ${toString r.workspace}'"
          }
        '') appWorkspaces
        # dinky's default bindings, trimmed to this setup: right Option, 5
        # workspaces. fullscreen fills the workspace; it is not macOS's
        # full screen. Every key and command: https://dinky.rodeo/configuration/
        + ''

          [mode.main]
          alt-1 = 'workspace 1'
          alt-2 = 'workspace 2'
          alt-3 = 'workspace 3'
          alt-4 = 'workspace 4'
          alt-5 = 'workspace 5'
          alt-shift-1 = 'move-window-to-workspace 1'
          alt-shift-2 = 'move-window-to-workspace 2'
          alt-shift-3 = 'move-window-to-workspace 3'
          alt-shift-4 = 'move-window-to-workspace 4'
          alt-shift-5 = 'move-window-to-workspace 5'
          alt-tab = 'workspace-back-and-forth'
          alt-h = 'focus left'
          alt-j = 'focus down'
          alt-k = 'focus up'
          alt-l = 'focus right'
          alt-shift-h = 'move left'
          alt-shift-j = 'move down'
          alt-shift-k = 'move up'
          alt-shift-l = 'move right'
          alt-minus = 'resize smart -50'
          alt-equal = 'resize smart +50'
          alt-f = 'fullscreen'
          alt-shift-f = 'layout floating tiling'
          # the äöü keys, close to the right hand: dinky's names follow the US
          # layout, so the Swiss ä key is `quote`, ö is `semicolon`, ü is
          # `left-bracket`
          alt-quote = 'layout accordion'
          alt-semicolon = 'layout tiles'
          alt-left-bracket = 'mode service'

          [mode.service]
          esc = ['reload-config', 'mode main']
          r = ['flatten-workspace-tree', 'mode main']
          alt-shift-h = ['join-with left', 'mode main']
          alt-shift-j = ['join-with down', 'mode main']
          alt-shift-k = ['join-with up', 'mode main']
          alt-shift-l = ['join-with right', 'mode main']
        '';
      };
    };
}
