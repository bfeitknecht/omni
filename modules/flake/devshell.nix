{
  perSystem =
    { pkgs, ... }:
    let
      # One formatter per file type (treefmt.toml). `nix fmt`, `just fmt`, CI
      # and Zed's format on save all run this, so the output is the same.
      treefmt = pkgs.writeShellApplication {
        name = "treefmt";
        runtimeInputs = with pkgs; [
          nixfmt
          prettier
          taplo
          just
          shfmt
        ];
        text = ''exec ${pkgs.lib.getExe pkgs.treefmt} "$@"'';
      };
    in
    {
      devShells.default = pkgs.mkShellNoCC {
        packages = with pkgs; [
          deadnix
          lixPackageSets.stable.nil
          treefmt
          just
          nix-output-monitor
          sops
          age
          shellcheck
        ];
      };

      formatter = treefmt;
    };
}
