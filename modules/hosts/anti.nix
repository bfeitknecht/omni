{ config, ... }:
let
  inherit (config.flake) modules;
in
{
  hosts.anti.system = "aarch64-darwin";

  flake.modules.darwin.anti = {
    imports = with modules.darwin; [
      apple
      homebrew
      tailscale
    ];

    # HostName and LocalHostName follow networking.hostName; install.sh sets
    # all three before the first switch
    networking.computerName = "anti";

    homebrew.casks = [
      ## development
      "zed"
      "ghostty"
      "rex-app"
      "opencode-desktop"
      "anomaly-hex"
      "orbstack"
      "utm"
      "saffsanity/sill/sill"
      ## security
      "proton-mail"
      "proton-pass"
      "protonvpn"
      ## web and mail
      "firefox"
      "thunderbird"
      ## creating
      "obsidian"
      "prusaslicer"
      "solidcraft"
      "audacity"
      ## communication
      "spotify"
      "whatsapp"
      "signal"
      "discord"
      ## rice
      "mikker/tap/dinky"
      "kindavim"
      "alvaldes/tap/jump"
      "vorssaint"
      "karabiner-elements"
    ];
  };

  flake.modules.homeManager.anti = { pkgs, ... }: {
    imports = with modules.homeManager; [
      apple
      ghostty
      keyboard
      opencode
      vorssaint
    ];

    # client for the ETH VPN, used by the ethz-vpn script
    home.packages = [ pkgs.openconnect ];
  };
}
