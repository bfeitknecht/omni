{
  # Generic Linux binaries (Python from uv, prebuilt language servers, wheels
  # with native code) expect /lib64/ld-linux-x86-64.so.2. NixOS has only a stub
  # there: "Could not start dynamically linked executable". nix-ld puts a real
  # loader there; it finds the libraries in the nixpkgs default set (zlib,
  # libstdc++, openssl, ...). Add a library here when a binary needs one more.
  flake.modules.nixos.default = {
    programs.nix-ld.enable = true;
  };
}
