{ inputs, ... }: {
  flake.modules.homeManager.default =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      imports = [ inputs.nix-index-database.homeModules.nix-index ];

      home.packages = with pkgs; [
        (comma.override { nix = config.nix.package; })
        nix-output-monitor
        lixPackageSets.stable.nil
        nixfmt
      ];

      programs.nix-index = {
        enable = true;
        symlinkToCacheHome = true;
        enableZshIntegration = false;
      };

      programs.nh = {
        enable = true;
        flake = lib.mkDefault "${config.home.homeDirectory}/Projects/omni";
      };

      nix = {
        package = lib.mkDefault pkgs.lixPackageSets.stable.lix;
        settings.extra-experimental-features = "nix-command flakes";

        # Resolve <nixpkgs> through the registry. This host has no channels.
        registry.nixpkgs.to = {
          type = "github";
          owner = "NixOS";
          repo = "nixpkgs";
          ref = "nixos-unstable";
        };
        nixPath = [ "nixpkgs=flake:nixpkgs" ];
      };
    };
}
