{ inputs, config, ... }:
let
  inherit (config) username;
in
{
  # nix-darwin installs and owns Homebrew itself; the taps are flake inputs,
  # so flake.lock decides the cask versions and `brew update` / `brew tap` do
  # nothing. Upgrade: `nh darwin switch --update`. The hosts list the casks.
  flake.modules.darwin.homebrew =
    { config, lib, ... }:
    {
      imports = [ inputs.nix-homebrew.darwinModules.nix-homebrew ];

      nix-homebrew = {
        enable = true;
        user = username;
        mutableTaps = false;
        taps = {
          "homebrew/homebrew-core" = inputs.homebrew-core;
          "homebrew/homebrew-cask" = inputs.homebrew-cask;
          "alvaldes/homebrew-tap" = inputs.homebrew-jump;
          "mikker/homebrew-tap" = inputs.homebrew-dinky;
          "saffsanity/homebrew-sill" = inputs.homebrew-sill;
          "sylvanfranklin/homebrew-raymarch" = inputs.homebrew-raymarch;
        };
      };

      homebrew = {
        enable = true;
        # cleanup must not untap them
        taps = map (lib.replaceStrings [ "/homebrew-" ] [ "/" ]) (lib.attrNames config.nix-homebrew.taps);
        # bring the casks to the locked versions, self-updating ones too
        # (greedy); never fetch a newer index
        onActivation = {
          cleanup = "zap";
          autoUpdate = false;
          upgrade = true;
        };
        greedyCasks = true;
      };

      # the casks' own updaters off: versions come from flake.lock. Zed,
      # Ghostty, Karabiner and Vorssaint have it in their own features.
      system.defaults.CustomUserPreferences =
        lib.genAttrs
          [
            # Sparkle
            "com.brnbw.dinky"
            "com.mitchellh.ghostty"
            "dev.kdrag0n.MacVirt" # OrbStack
            "ch.protonvpn.mac"
            "mo.com.sleeplessmind.kindaVim"
            "com.superlogical.rex"
          ]
          (_: {
            SUEnableAutomaticChecks = false;
            SUAutomaticallyUpdate = false;
          })
        //
          lib.genAttrs
            [
              # Mozilla: the enterprise policies, read from the defaults domain
              "org.mozilla.firefox"
              "org.mozilla.thunderbird"
            ]
            (_: {
              EnterprisePoliciesEnabled = true;
              DisableAppUpdate = true;
            })
        // {
          "com.alvaldes.jump" = {
            updateCheckSchedule = "off";
            # Keep Cmd-Shift-F and Cmd-Shift-J available to apps.
            KeyboardShortcuts_activateSearch = false;
            KeyboardShortcuts_activateScroll = false;
          };
          # its own updater
          "me.saffer.sill.mac".updateCheck = false;
        };
    };
}
