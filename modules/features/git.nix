{ inputs, ... }:
{
  flake.modules.homeManager.default = { lib, pkgs, ... }: {
    programs.git = {
      enable = true;
      settings = {
        # git 3.0 default branch. Objects stay SHA-1: Nix cannot read a
        # SHA-256 repo as a flake (NixOS/nix#9980, 2026-12-17).
        init.defaultBranch = "main";
        # HTTPS to Forgejo with the token tea stores (`tea login add`);
        # GitHub: gh adds its own helper (programs.gh.gitCredentialHelper)
        credential."https://git.0xbf.ch".helper = "!${lib.getExe pkgs.tea} login helper";
      };
      ignores = [
        ".direnv/"
        ".private/"
        ".DS_Store"
      ];
    };

    programs.delta = {
      enable = true;
      enableGitIntegration = true;
      options = {
        navigate = true;
        line-numbers = true;
      };
    };

    programs.gh = {
      enable = true;
      extensions = with pkgs; [
        gh-dash
        gh-enhance
      ];
    };
    home.packages = with pkgs; [
      tea
      glab
      # Tangled
      inputs.tg.packages.${pkgs.stdenv.hostPlatform.system}.tg
    ];
  };

  # the commit identity; the signing key is in gpg.nix
  flake.modules.homeManager.user.programs.git.settings.user = {
    name = "Basil Feitknecht";
    email = "bfeitknecht@ethz.ch";
  };
}
