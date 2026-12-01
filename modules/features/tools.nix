{
  flake.modules.homeManager.default = { config, pkgs, ... }: {
    programs.ripgrep.enable = true;
    programs.fd.enable = true;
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

    home.packages = with pkgs; [
      aichat
      dust
      yq
      sd
      dysk
      uutils-coreutils-noprefix
      age
      sops
      lua
      proton-pass-cli
    ];

    # aichat loads <config-dir>/.env itself; sops renders it. Content is the
    # Mistral Vibe sign-in key (MISTRAL_API_KEY=...), the same one opencode's
    # mistral provider reads (agents.nix).
    sops.secrets."aichat/env" = {
      path = "${config.xdg.configHome}/aichat/.env";
    };
  };
}
