{
  flake.modules.homeManager.default =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      home.packages = [
        # nixpkgs ships zimfw.zsh without a bin wrapper
        (pkgs.writeShellScriptBin "zimfw" ''
          exec ${pkgs.zimfw}/zimfw.zsh "$@"
        '')
      ];

      # `nix shell` (also under nom, which execs the real nix and never sees
      # the any-nix-shell wrappers) starts $SHELL when no --command is given.
      # Without this, GUI-launched sessions have no SHELL and it drops into an
      # unstyled bash. The login shell of each platform: NixOS has no /bin/zsh.
      home.sessionVariables.SHELL =
        if pkgs.stdenv.hostPlatform.isDarwin then "/bin/zsh" else "/run/current-system/sw/bin/zsh";

      programs.zsh = {
        enable = true;
        dotDir = "${config.xdg.configHome}/zsh";
        defaultKeymap = "emacs";
        # zimfw's completion module owns compinit
        enableCompletion = false;
        history = {
          size = 100000;
          save = 100000;
          share = true;
          path = "${config.xdg.stateHome}/zsh/.zsh_history";
        };

        initContent = lib.mkMerge [
          # before every integration: they need compinit and zim's keymap
          (lib.mkOrder 960 ''
            ZIM_CONFIG_FILE="${config.xdg.configHome}/zsh/zimrc"
            ZIM_HOME="${config.xdg.cacheHome}/zsh/zim"
            # installs missing modules and (re)builds init.zsh when outdated
            if [[ ! -e "''${ZIM_HOME}/init.zsh" ]] || [[ "''${ZIM_CONFIG_FILE}" -nt "''${ZIM_HOME}/init.zsh" ]]; then
              source ${pkgs.zimfw}/zimfw.zsh init || print -u2 "Zim failed to update the shell modules."
            fi
            [[ -e "''${ZIM_HOME}/init.zsh" ]] && source "''${ZIM_HOME}/init.zsh"
          '')
          (lib.mkIf pkgs.stdenv.hostPlatform.isDarwin ''
            [[ -x /opt/homebrew/bin/brew ]] && eval "$(/opt/homebrew/bin/brew shellenv)"
          '')
          (lib.mkOrder 1000 ''
            alias nv='nvim'

            # Ctrl, Alt and Shift combos without a binding do nothing, as in
            # nushell. Ghostty and Rex send them as CSI u (`ESC[13;5u`) or
            # modifyOtherKeys (`ESC[27;5;13~`) sequences; without a binding
            # zle prints their tail (`;5u`). Keycodes 1-127, modifiers 2-8.
            _omni-ignore() {}
            zle -N _omni-ignore
            () {
              local c m
              for c in {1..127}; do
                for m in {2..8}; do
                  bindkey "\e[$c;''${m}u" _omni-ignore
                  bindkey "\e[27;$m;$c~" _omni-ignore
                done
              done
            }

            # rm moves to the trash, as in nushell (tools.nix: `trash`).
            # The options (-rf) are dropped; `command rm` deletes for good.
            rm() {
              local -a files
              local f opts=1
              for f in "$@"; do
                if (( opts )) && [[ $f == -- ]]; then opts=0
                elif (( opts )) && [[ $f == -?* ]]; then :
                else
                  [[ $f == -* ]] && f=./$f
                  files+=("$f")
                fi
              done
              (( $#files )) || { print -u2 "rm: missing operand"; return 1; }
              trash "''${files[@]}"
            }
          '')
        ];
      };

      xdg.configFile."zsh/zimrc".text = ''
        zmodule environment
        zmodule input
        zmodule completion
        zmodule zsh-users/zsh-autosuggestions
        zmodule zsh-users/zsh-syntax-highlighting
      '';
    };
}
