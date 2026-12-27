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
      pkgs,
      ...
    }:
    let
      providers = [
        "anthropic"
        "mistral"
        "openrouter"
      ];
    in
    {
      sops.secrets = lib.genAttrs (map (p: "opencode/${p}") providers) (_: { });

      xdg.configFile = {
        "opencode/AGENTS.md".source = ./agents.md;
        "opencode/opencode.json".text = builtins.toJSON {
          "$schema" = "https://opencode.ai/config.json";
          providers =
            lib.genAttrs providers (p: {
              settings.apiKey = "{file:${config.sops.secrets."opencode/${p}".path}}";
            })
            // {
              claude-agent.settings.configDir = config.home.sessionVariables.CLAUDE_CONFIG_DIR;
            };
        };
      };

      home.packages = with pkgs; [
        opencode
        claude-code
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
