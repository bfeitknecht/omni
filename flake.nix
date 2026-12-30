{
  description = "omni";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-homebrew.url = "github:zhaofengli/nix-homebrew";
    # the taps: flake.lock pins every cask version (features/homebrew.nix)
    homebrew-core = {
      url = "github:Homebrew/homebrew-core";
      flake = false;
    };
    homebrew-cask = {
      url = "github:Homebrew/homebrew-cask";
      flake = false;
    };
    homebrew-dinky = {
      # Pinned to dinky 0.34, the last release on native Spaces. 0.34 cannot
      # move windows between Spaces on macOS 27.3 or later: stay below it.
      url = "github:mikker/homebrew-tap/a92e4a0103e2f692286e615d640dc493dc0ffe16";
      flake = false;
    };
    homebrew-jump = {
      url = "github:alvaldes/homebrew-tap";
      flake = false;
    };
    homebrew-sill = {
      url = "github:saffsanity/homebrew-sill";
      flake = false;
    };
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    microvm = {
      url = "github:astro/microvm.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # declarative disks for nixos-anywhere (hosts/devil.nix)
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nvf = {
      url = "github:notashelf/nvf";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    opencode = {
      url = "github:anomalyco/opencode/v2.7.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # apex brand/: the wallpapers (features/apple.nix)
    apex = {
      url = "github:bfeitknecht/apex";
      flake = false;
    };
    # tg: the Tangled CLI (features/git.nix); nixpkgs#tg is a Telegram client
    tg = {
      url = "github:alyraffauf/tg";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Rex (Superlogical), prebuilt; stable has no release yet
    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/preview.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs: inputs.flake-parts.lib.mkFlake { inherit inputs; } (inputs.import-tree ./modules);
}
