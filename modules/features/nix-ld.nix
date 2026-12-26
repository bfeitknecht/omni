{
  # Prebuilt language servers and Python wheels need the Linux loader.
  flake.modules.nixos.default.programs.nix-ld.enable = true;
}
