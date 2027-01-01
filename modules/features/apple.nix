{ inputs, config, ... }:
let
  user = config.username;
in
{
  flake.modules.darwin.apple =
    { config, lib, ... }:
    {
      security.pam.services.sudo_local = {
        touchIdAuth = true;
        reattach = true;
      };

      system.activationScripts.preActivation.text = ''
        /bin/mkdir -p /Library/Preferences/FeatureFlags/Domain
      '';

      system.defaults = {
        # Hex uses Fn for dictation.
        hitoolbox.AppleFnUsageType = "Do Nothing";

        # macOS adds Finder and Trash to this list.
        dock = {
          autohide = true;
          show-recents = false;
          tilesize = 128;
          persistent-apps = [
            "/System/Applications/System Settings.app"
            "/Applications/Ghostty.app"
            "/Applications/Rex.app"
            "/Applications/OpenCode.app"
            "/Applications/Zed.app"
            "/Applications/Spotify.app"
            "/System/Volumes/Preboot/Cryptexes/App/System/Applications/Safari.app"
          ];
          persistent-others = [
            {
              folder = {
                path = "/Users/${user}/Downloads";
                displayas = "folder";
              };
            }
          ];
          # workspaces are numbered Spaces in order: the Spaces must not
          # reorder themselves, and Cmd-Tab must not jump to another Space
          mru-spaces = false;
        };

        # Keep desktop margins so macOS does not clip the dinky border.
        WindowManager = {
          StandardHideDesktopIcons = true;
          HideDesktop = true;
          StandardHideWidgets = true;
          StageManagerHideWidgets = true;
          EnableStandardClickToShowDesktop = false;
          EnableTiledWindowMargins = true;
        };

        CustomSystemPreferences."/Library/Preferences/com.apple.loginwindow".UsesLargeDateTime = false;
        # Hide the floating Write with Siri button after restart (macOS 27).
        CustomSystemPreferences."/Library/Preferences/FeatureFlags/Domain/WritingTools".LightweightUI_macOS.Enabled =
          false;

        finder = {
          QuitMenuItem = true;
          CreateDesktop = false;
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
          Clicking = true;
          TrackpadRightClick = true;
        };

        NSGlobalDomain = {
          AppleShowAllExtensions = true;
          NSAutomaticCapitalizationEnabled = false;
          NSAutomaticSpellingCorrectionEnabled = false;
          NSAutomaticPeriodSubstitutionEnabled = false;
          NSAutomaticInlinePredictionEnabled = false;
          # Cmd-Tab and Dock clicks switch Spaces the fast way (dinky's
          # follow-app-activation needs this off)
          AppleSpacesSwitchOnActivate = false;
          # Pin the menu bar setting so a switch cannot hide it on the desktop.
          _HIHideMenuBar = false;
        };
      };

      # Control Center: 2 = show, 18 = show when active, 24 = hide.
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
      system.defaults.CustomUserPreferences.NSGlobalDomain = {
        AppleActionOnDoubleClick = "None";
        AppleMiniaturizeOnDoubleClick = 0;
        # small window corners (macOS 26 rounds them at about 26 pt): an
        # undocumented AppKit default; apps read it at login
        NSConvolutionOverride1 = 4.0;
      };
      system.defaults.CustomUserPreferences."com.apple.Siri".StatusMenuVisible = false;

      # GUI apps start outside the login shell.
      launchd.user.envVariables = lib.getAttrs [
        "SHELL"
        "CARGO_HOME"
        "GOPATH"
        "KUBECONFIG"
        "KUBECACHEDIR"
        "NPM_CONFIG_CACHE"
        "NPM_CONFIG_USERCONFIG"
        "CLAUDE_CONFIG_DIR"
        "VIBE_HOME"
      ] config.home-manager.users.${user}.home.sessionVariables;
    };

  flake.modules.homeManager.apple =
    { lib, pkgs, ... }:
    let
      workspaces = 5;

      # dinky [[rules]]: the app (bundle id, or name for Rex) and its workspace.
      # 1 terminal, 2 editor, 3 browser, 4 communication, 5 music.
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
          workspace = 4;
          float = true;
        }
        {
          match = "app-id = 'org.whispersystems.signal-desktop'";
          workspace = 4;
        }
        {
          match = "app-id = 'com.hnc.Discord'";
          workspace = 4;
          float = true;
        }
        {
          match = "app-id = 'com.spotify.client'";
          workspace = 5;
        }
      ];
    in
    {
      home.file = {
        "Pictures/Wallpapers/NULL.heic".source =
          inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.wallpaper;
        "Pictures/Screenshots/.keep".text = "";
        # no "Last login: ..." line when a terminal opens (login(1) reads it)
        ".hushlogin".text = "";
      };

      xdg.configFile."dinky/dinky.toml".text = ''
        #:schema https://dinky.rodeo/schemas/dinky.json
        workspaces = ${toString workspaces}

        [modifiers]
        alt = 'right'

        [gaps]
        inner = 0
        outer = 6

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
      + ''

        [mode.main]
      ''
      + lib.concatMapStrings (i: ''
        alt-${toString i} = 'workspace ${toString i}'
        alt-shift-${toString i} = 'move-window-to-workspace ${toString i}'
      '') (lib.range 1 workspaces)
      + ''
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
        # layout, so the Swiss ä key is `quote`, ö is `semicolon`, ü is `left-bracket`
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
}
