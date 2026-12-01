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
        comma
        nix-output-monitor
        # the Nix language server and formatter in every directory, also
        # without a dev shell (Zed, nvim)
        # nil links libnixexpr: take the lix-built one
        lixPackageSets.stable.nil
        nixfmt
      ];

      # nix-index/nix-locate wrapped with the prebuilt database (no full
      # nixpkgs eval); the cache symlink is what comma's handler checks
      programs.nix-index = {
        enable = true;
        symlinkToCacheHome = true;
        enableZshIntegration = false;
      };

      programs.nh = {
        enable = true;
        # `nh darwin switch` / `nh os switch` work bare from anywhere;
        # the repos live in ~/Projects/<name> on every host
        flake = lib.mkDefault "${config.home.homeDirectory}/Projects/omni";
      };

      # lix everywhere: HM generates ~/.config/nix/nix.conf validated against
      # this package; the daemon side is owned by the hosts (nix.package) or
      # the lix installer (darwin, nix.enable = false)
      nix = {
        package = lib.mkDefault pkgs.lixPackageSets.stable.lix;
        settings.extra-experimental-features = "nix-command flakes";

        # <nixpkgs> resolves through the flake registry -- HM's default nixPath
        # points at per-user channels that don't exist in flakes-land (the
        # "Nix search path entry does not exist" warnings), and nix-index needs
        # a resolvable <nixpkgs> to build its database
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
