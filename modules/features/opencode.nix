{ lib, ... }:
let
  unfree.nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "claude-code";
in
{
  flake.modules.nixos.default = unfree;
  flake.modules.darwin.default = unfree;

  # Zed uses OpenCode over ACP. See agents.md for the project CLI rules.
  flake.modules.homeManager.opencode =
    {
      config,
      lib,
      options,
      pkgs,
      ...
    }:
    let
      providers = [
        "anthropic"
        "mistral" # the Vibe sign-in key
        "openrouter"
      ];
      # Skip file-based providers until the account has a SOPS file.
      keys = options.sops.defaultSopsFile.isDefined;
    in
    {
      # File references keep API keys out of child process environments.
      sops.secrets = lib.mkIf keys (lib.genAttrs (map (p: "opencode/${p}") providers) (_: { }));

      xdg.configFile = {
        "opencode/AGENTS.md".source = ./agents.md;
        "opencode/opencode.json".text = builtins.toJSON {
          "$schema" = "https://opencode.ai/config.json";
          providers =
            lib.optionalAttrs keys (
              lib.genAttrs providers (p: {
                settings.apiKey = "{file:${config.sops.secrets."opencode/${p}".path}}";
              })
            )
            // {
              # Use the same config directory as the Claude CLI.
              claude-agent.settings.configDir = config.home.sessionVariables.CLAUDE_CONFIG_DIR;
            };
        };
      };

      home.packages = with pkgs; [
        opencode
        # Opus and Sonnet 5.6 need Claude Code >= 2.1.354.
        (
          if lib.versionAtLeast claude-code.version "2.1.354" then
            claude-code
          else
            claude-code.override {
              manifest = {
                version = "2.1.358";
                platforms = {
                  linux-x64 = {
                    binary = "claude.zst";
                    checksum = "b6c7bb2d1f4e027908d26d995486368c4e28b394a9f2534d3dadfbc1660b3612";
                  };
                  darwin-arm64 = {
                    binary = "claude.zst";
                    checksum = "10d701d71c8f1905ae74e59ce61f726a2a2e728f4759c0d3d8e700e15ea6d817";
                  };
                };
              };
            }
        )
        mistral-vibe
      ];

      # Use the project host’s Nix binary. Zed’s prebuilt binary may fail on NixOS.
      programs.zed-editor.userSettings.agent_servers = {
        opencode = {
          type = "custom";
          command = "opencode";
          args = [ "acp" ];
        };
        # Vibe and the Mistral API have separate usage limits.
        mistral-vibe = {
          type = "custom";
          command = "vibe-acp";
          args = [ ];
        };
      };
    };
}
