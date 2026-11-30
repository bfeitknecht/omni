{ inputs, config, ... }:
let
  system = "aarch64-darwin";
in
{
  flake.darwinConfigurations.anti = inputs.nix-darwin.lib.darwinSystem {
    modules = [
      { nixpkgs.hostPlatform = system; }
      {
        imports = [ config.flake.modules.darwin.default ];
      }
      inputs.nix-homebrew.darwinModules.nix-homebrew
      {
        # all three macOS names (HostName sets LocalHostName too);
        # install.sh sets them before the first switch
        networking.hostName = "anti";
        networking.computerName = "anti";

        # Only tailscaled (launchd daemon) runs Tailscale SSH on macOS, no menu bar icon.
        # First start: `sudo tailscale up --ssh --accept-routes --advertise-tags=tag:anti`.
        services.tailscale.enable = true;
        # nix-darwin links /etc/resolver/ts.net into /etc/static; tailscaled
        # writes /etc/resolver itself and refuses the symlink ("openat
        # ts.net: path escapes from parent"), so the DNS setup fails
        environment.etc."resolver/ts.net".enable = inputs.nixpkgs.lib.mkForce false;

        # nix-darwin installs and owns Homebrew itself; the taps are flake
        # inputs, so flake.lock decides the cask versions and `brew update`
        # / `brew tap` do nothing. Upgrade: `nh darwin switch --update`.
        nix-homebrew = {
          enable = true;
          user = config.flake.username;
          mutableTaps = false;
          taps = {
            "homebrew/homebrew-core" = inputs.homebrew-core;
            "homebrew/homebrew-cask" = inputs.homebrew-cask;
            "mikker/homebrew-tap" = inputs.homebrew-dinky;
            "saffsanity/homebrew-sill" = inputs.homebrew-sill;
          };
        };

        # the casks' own updaters off: versions come from flake.lock. Zed,
        # Ghostty and Karabiner have it in their configs (features/).
        system.defaults.CustomUserPreferences =
          inputs.nixpkgs.lib.genAttrs
            [
              # Sparkle
              "com.brnbw.dinky"
              "com.mitchellh.ghostty"
              "dev.kdrag0n.MacVirt" # OrbStack
              "ch.protonvpn.mac"
              "mo.com.sleeplessmind.kindaVim"
            ]
            (_: {
              SUEnableAutomaticChecks = false;
              SUAutomaticallyUpdate = false;
            })
          // {
            # their own updaters
            "com.vorssaint.utils".autoCheckUpdates = false;
            "me.saffer.sill.mac".updateCheck = false;
          };

        homebrew = {
          # cleanup must not untap them
          taps = [
            "homebrew/core"
            "homebrew/cask"
            "mikker/tap"
            "saffsanity/sill"
          ];
          enable = true;
          # bring the casks to the locked versions, self-updating ones too
          # (greedy); never fetch a newer index
          onActivation = {
            cleanup = "zap";
            autoUpdate = false;
            upgrade = true;
          };
          greedyCasks = true;
          casks = [
            ## development
            "zed"
            "ghostty"
            "orbstack"
            "utm"
            "saffsanity/sill/sill"
            ## security
            "proton-mail"
            "proton-pass"
            "protonvpn"
            # creating
            "obsidian"
            "prusaslicer"
            "audacity"
            ## communication
            "spotify"
            "whatsapp"
            "signal"
            "discord"
            ## rice: the tiler and the vim motions
            "mikker/tap/dinky"
            "kindavim"
            "vorssaint"
            "karabiner-elements"
            # "ukulele" "hammerspoon"
          ];
        };
      }
    ];
  };
}
