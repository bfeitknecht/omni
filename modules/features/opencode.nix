{ lib, ... }:
let
  # the only unfree package
  unfree.nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "claude-code";
in
{
  flake.modules.nixos.default = unfree;
  flake.modules.darwin.default = unfree;

  # opencode is the one coding agent (pkgs.opencode). Zed reaches it over ACP, aichat
  # (aichat.nix) is the one-off CLI. No MCP servers: the agent uses the CLIs agents.md names.
  # Who runs it: bf on anti (hosts/anti.nix), ai on devil (agent.nix).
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
        "anthropic" # the spare key; the Claude plan is claude-agent below
        "mistral" # the Vibe sign-in key
        "openrouter"
      ];
      # an account without a sops file yet (a new ai) runs on the Claude plan only
      keys = options.sops.defaultSopsFile.isDefined;
    in
    {
      # sops renders each key to a file; opencode reads it at start
      # ({file:...}), so no key sits in an env var a command could print.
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
              # the Claude plan: opencode runs `claude` from PATH for the model
              # calls only. Login once per account: docs/bootstrap.md.
              claude-agent.settings.configDir = config.home.sessionVariables.CLAUDE_CONFIG_DIR;
            };
        };
      };

      home.packages = with pkgs; [
        opencode
        claude-code
        mistral-vibe
      ];

      # Zed starts this opencode from PATH, on the machine that has the
      # project. Not the one from Zed's registry: a prebuilt binary, which
      # NixOS cannot run.
      programs.zed-editor.userSettings.agent_servers = {
        opencode = {
          type = "custom";
          command = "opencode";
          args = [ "acp" ];
        };
        # Mistral's own agent: only Mistral's products use the Vibe plan
        # allowance (since 2026-12-01; opencode and aichat use the API
        # allowance). Login once per account: `vibe --setup`.
        mistral-vibe = {
          type = "custom";
          command = "vibe-acp";
          args = [ ];
        };
      };
    };
}
