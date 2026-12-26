{ config, lib, ... }:
let
  inherit (config.flake.overlays) lix;
in
{
  # Select nil and nix-direnv at their call sites to avoid overlay recursion.
  flake.overlays.lix =
    _final: prev:
    lib.genAttrs [
      "colmena"
      "nix-du"
      "nix-eval-jobs"
      "nix-fast-build"
      "nix-init"
      "nix-serve-ng"
      "nix-update"
      "nixos-anywhere"
      "nixpkgs-review"
      "nixpkgs-reviewFull"
      "nurl"
    ] (name: prev.lixPackageSets.stable.${name});

  flake.modules.nixos.default.nixpkgs.overlays = [ lix ];
  flake.modules.darwin.default.nixpkgs.overlays = [ lix ];
}
