{ inputs, ... }:
{
  flake.modules.homeManager.default = { pkgs, lib, ... }: {
    programs.ripgrep.enable = true;
    programs.fd.enable = true;
    programs.jq.enable = true;
    programs.eza.enable = true;
    programs.bottom.enable = true;
    programs.uv.enable = true;

    programs.lazygit.enable = true;
    programs.lazydocker.enable = true;
    programs.lazysql.enable = true;

    programs.zoxide = {
      enable = true;
      options = [ "--cmd cd" ];
    };

    # f to correct the previous command
    programs.pay-respects = {
      enable = true;
      options = [
        "--alias"
        "--nocnf"
      ];
    };

    # File manager. Text previews go through bat, so yazi highlights exactly
    # like cat and the pager (theme.nix: bat in ANSI colours).
    programs.yazi = {
      enable = true;
      enableZshIntegration = true;
      enableNushellIntegration = true;
      settings.plugin.prepend_previewers = [
        {
          mime = "text/*";
          run = ''piper -- bat --plain --color=always --paging=never "$1"'';
        }
      ];
    };

    programs.tealdeer = {
      enable = true;
      settings = {
        display = {
          compact = false;
          use_pager = true;
        };
        updates = {
          auto_update = true;
        };
      };
    };

    home.packages =
      with pkgs;
      [
        dust
        yq
        sd
        dysk
        uutils-coreutils-noprefix
        # age 1.4.0 until nixpkgs has it (packages/age.nix)
        inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.age
        sops
        lua
      ]
      # `trash <path>`: to the trash, not gone. macOS has /usr/bin/trash (the
      # Finder Trash); Linux gets trash-cli (~/.local/share/Trash, the same
      # place nushell's rm uses): trash-list, trash-restore, trash-empty.
      ++ lib.optional stdenv.hostPlatform.isLinux trash-cli;
  };

  flake.modules.homeManager.user = { pkgs, ... }: {
    home.packages = [ pkgs.proton-pass-cli ];
  };
}
