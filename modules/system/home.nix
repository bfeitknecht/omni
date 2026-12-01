{ inputs, ... }:
let
  embedded.home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
  };
in
{
  flake.modules = {
    nixos.default.imports = [
      inputs.home-manager.nixosModules.home-manager
      embedded
    ];
    darwin.default.imports = [
      inputs.home-manager.darwinModules.home-manager
      embedded
    ];

    homeManager.default = { pkgs, ... }: {
      home.stateVersion = "26.11";

      # Home Manager inside NixOS turns this on; the standalone home must match
      fonts.fontconfig.enable = pkgs.stdenv.hostPlatform.isLinux;

      # XDG everywhere -- including darwin, where nushell et al. would
      # otherwise fall back to ~/Library/Application Support
      xdg.enable = true;

      # machines with pre-existing dotfiles: back up on first switch instead
      # of failing the activation
      home.backupFileExtension = "backup";
    };
  };
}
