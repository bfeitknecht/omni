{ inputs, ... }:
{
  flake.modules.homeManager.default = { pkgs, ... }: {
    programs.git = {
      enable = true;
      lfs.enable = true;
      settings = {
        # git 3.0 default branch. Objects stay SHA-1: Nix cannot read a
        # SHA-256 repo as a flake (NixOS/nix#9980, 2026-12-17).
        init.defaultBranch = "main";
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
