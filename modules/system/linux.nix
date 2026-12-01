{ config, ... }:
let
  inherit (config) username;
in
{
  flake.modules.nixos.default = { pkgs, ... }: {
    time.timeZone = "Europe/Zurich";
    system.stateVersion = "26.11";

    # lix is the system nix (the nixpkgs default is upstream nix);
    # root/sudo nix (nh os switch) reads /etc/nix/nix.conf, not the HM user config
    nix = {
      package = pkgs.lixPackageSets.stable.lix;
      settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        # no channels (no ~/.nix-defexpr), and the per-user nix links under
        # ~/.local/state/nix, not in ~ (features/xdg.nix)
        use-xdg-base-directories = true;
      };
      channel.enable = false;
    };

    # no .home -- NixOS derives /home/<name> for isNormalUser
    users.users.${username} = {
      isNormalUser = true;
      extraGroups = [ "wheel" ];
      shell = pkgs.zsh;
    };

    # ssh from Ghostty sends TERM=xterm-ghostty; without its terminfo, zle
    # has no terminal definition (broken echo, broken line editing)
    environment.systemPackages = [ pkgs.ghostty.terminfo ];

    programs.zsh = {
      enable = true;
      # zim's completion module owns compinit (features/zsh.nix) -- the NixOS
      # /etc/zshrc must not run it first
      enableCompletion = false;
    };

    security.sudo.wheelNeedsPassword = false;
  };
}
