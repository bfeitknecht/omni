{
  flake.modules.homeManager.user =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      # Ctrl-R ignores --shell. The default "auto" also shows untagged history.
      shellConfig =
        shell:
        (pkgs.formats.toml { }).generate "atuin-${shell}.toml" (
          config.programs.atuin.settings
          // {
            search.shells = [ shell ];
          }
        );
    in
    {
      programs.atuin = {
        enable = true;
        enableZshIntegration = true;
        settings = {
          # enter pulls the selection into the buffer, it does not run it
          enter_accept = false;
          # Failed commands and commands with a known secret format stay out.
          # `atuin history prune` applies the secret filter to old entries.
          store_failed = false;
          secrets_filter = true;
          sync_address = "https://atuin.0xbf.ch";
          ai.enabled = false;
          key_path = config.sops.secrets."atuin/key".path;
          # XDG, no ~/.atuin (the default since 18.x). Config stays in
          # ~/.config/atuin while ~/.atuin/config.toml does not exist.
          data_dir = "${config.xdg.dataHome}/atuin";
          logs.dir = "${config.xdg.stateHome}/atuin/logs";
        };
        enableNushellIntegration = true;
        # keep the up arrow as plain history navigation -- ctrl-r is the picker
        flags = [ "--disable-up-arrow" ];
        # atuin rewrites config.toml itself; let HM own the file
        forceOverwriteSettings = true;
      };

      xdg.configFile."atuin/nu/config.toml".source = shellConfig "nu";
      xdg.configFile."atuin/zsh/config.toml".source = shellConfig "zsh";
      programs.nushell.extraEnv = ''
        $env.ATUIN_CONFIG_DIR = "${config.xdg.configHome}/atuin/nu"
      '';

      # Noninteractive search needs an explicit shell filter.
      programs.zsh.initContent = lib.mkAfter ''
        export ATUIN_CONFIG_DIR="${config.xdg.configHome}/atuin/zsh"
        _zsh_autosuggest_strategy_atuin() {
          suggestion=$(ATUIN_QUERY="$1" atuin search --cmd-only --author '$all-user' --shell zsh --limit 1 --search-mode prefix 2>/dev/null)
        }
      '';

      # atuin login from sops (atuin/key = key file, atuin/password = account password).
      # The session token lives in atuin's own store, so login runs at activation.
      sops.secrets = lib.genAttrs [ "atuin/key" "atuin/password" ] (_: { });

      home.activation.atuinLogin =
        let
          atuin = lib.getExe config.programs.atuin.package;
          key = config.sops.secrets."atuin/key".path;
          password = config.sops.secrets."atuin/password".path;
        in
        lib.hm.dag.entryAfter [ "sopsSecretsWait" "linkGeneration" ] ''
          if waitForSecret ${key} && waitForSecret ${password}; then
            if [[ -v DRY_RUN ]]; then
              echo "${atuin} login --username ${config.home.username} --password - --key \"\" < ${password}"
            elif ! atuinOut=$(${atuin} login --username ${config.home.username} --password - --key "" < ${password} 2>&1); then
              warnEcho "atuin: login failed (no network?). Switch again, or: atuin login"
              warnEcho "$atuinOut"
            fi
            unset atuinOut
          else
            warnEcho "atuin: the sops secrets are missing, not logged in. Switch again when sops-nix has run."
          fi
        '';
    };

  # OpenCode logs its commands with the author `opencode`. This is the plugin
  # that `atuin setup` installs for OpenCode 2.
  flake.modules.homeManager.opencode =
    { config, pkgs, ... }:
    let
      atuin = config.programs.atuin.package;
    in
    {
      xdg.configFile."opencode/plugins/atuin.ts".source = pkgs.runCommand "atuin.ts" { } ''
        substitute ${atuin.src}/crates/atuin-common/res/harnesstools/opencode/atuin.v2.ts $out \
          --replace-fail 'const ATUIN = "atuin";' 'const ATUIN = "${pkgs.lib.getExe atuin}";'
      '';
    };

  # ai has no key for the history of bf: a local database without sync.
  flake.modules.homeManager.agent =
    { config, ... }:
    {
      programs.atuin = {
        enable = true;
        enableBashIntegration = false;
        enableNushellIntegration = false;
        enableZshIntegration = false;
        settings = {
          auto_sync = false;
          update_check = false;
          ai.enabled = false;
          store_failed = false;
          secrets_filter = true;
          data_dir = "${config.xdg.dataHome}/atuin";
          logs.dir = "${config.xdg.stateHome}/atuin/logs";
        };
        forceOverwriteSettings = true;
      };
    };
}
