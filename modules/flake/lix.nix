{ config, lib, ... }:
let
  inherit (config.flake.overlays) lix;
in
{
  # Bind the nix-ecosystem tools to lixPackageSets.stable variants. nixos-rebuild-ng,
  # nix-direnv and nil must stay out: binding them forces the lix scope during config
  # eval -- infinite recursion. (nixos-rebuild-ng is re-bound by installer-tools anyway.)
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
