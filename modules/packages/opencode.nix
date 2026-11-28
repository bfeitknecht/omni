# packages.opencode (x86_64-linux): OpenCode v2 (npm @opencode/cli;
# opencode-ai stays on 1.x), for devil (features/nixos/agents.nix).
# nixpkgs lags behind; bump version and hash here.
# The prebuilt Bun binary needs only glibc. It is not patched: patchelf would
# break the bundle Bun appends to the file; nix-ld on devil provides the
# loader.
{ lib, ... }:
let
  package =
    { stdenvNoCC, fetchurl }:
    stdenvNoCC.mkDerivation (finalAttrs: {
      pname = "opencode";
      version = "2.4.0";
      src = fetchurl {
        url = "https://registry.npmjs.org/@opencode/cli-linux-x64/-/cli-linux-x64-${finalAttrs.version}.tgz";
        hash = "sha256-Fj95De/tWRHlL+jWabamtzf7zx2OAHEgc6qrsKRw5Ho=";
      };
      dontBuild = true;
      dontStrip = true;
      dontPatchELF = true;
      installPhase = ''
        install -Dm755 bin/opencode $out/bin/opencode
      '';
      meta.mainProgram = "opencode";
    });
in
{
  perSystem =
    { pkgs, system, ... }:
    {
      packages = lib.optionalAttrs (system == "x86_64-linux") {
        opencode = pkgs.callPackage package { };
      };
    };
}
