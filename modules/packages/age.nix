{
  # packages.age: age 1.4.0. It makes post-quantum keys (age1pq1…) the default
  # and warns on every use of a legacy X25519 key. Delete this file when
  # nixpkgs has age >= 1.4.0.
  perSystem =
    { pkgs, ... }:
    {
      packages.age = pkgs.age.overrideAttrs (
        finalAttrs: _: {
          version = "1.4.0";
          src = pkgs.fetchFromGitHub {
            owner = "FiloSottile";
            repo = "age";
            tag = "v${finalAttrs.version}";
            hash = "sha256-nigbTdhVWlG9Hc6zuMg2Fdxub3AxMul9YIlV1yGhKtA=";
          };
        }
      );
    };
}
