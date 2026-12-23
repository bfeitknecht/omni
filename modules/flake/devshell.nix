{
  perSystem =
    { pkgs, self', ... }:
    let
      # One formatter per file type (treefmt.toml). `nix fmt` and Zed's format
      # on save both run this, so the output is the same.
      treefmt = pkgs.writeShellApplication {
        name = "treefmt";
        runtimeInputs = with pkgs; [
          nixfmt
          prettier
          shfmt
          ruff
          just
        ];
        text = ''exec ${pkgs.lib.getExe pkgs.treefmt} "$@"'';
      };
    in
    {
      devShells.default = pkgs.mkShellNoCC {
        packages = with pkgs; [
          # nil links libnixexpr -- take the lix-built one
          lixPackageSets.stable.nil
          treefmt
          just
          nix-output-monitor
          sops
          self'.packages.age
          shellcheck
          (python3.withPackages (p: [ p.aiohttp ]))
          uv
          ruff
          ty
        ];
      };

      formatter = treefmt;
    };
}
