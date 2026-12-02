{ inputs, lib, ... }:
let
  # the only unfree package
  unfree.nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "claude-code";
in
{
  flake.modules.nixos.default = unfree;
  flake.modules.darwin.default = unfree;

  # opencode is the one coding agent (pkgs.opencode). Zed reaches it over ACP, aichat
  # (aichat.nix) is the one-off CLI. No MCP servers: the agent uses the CLIs agents.md names.
  flake.modules.homeManager.default =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      providers = [
        "anthropic" # the spare key; the Claude plan is claude-agent below
        "mistral" # the Vibe sign-in key
        "openrouter"
      ];
    in
    {
      # sops renders each key to a file; opencode reads it at start
      # ({file:...}), so no key sits in an env var a command could print.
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
              # the Claude plan: opencode runs `claude` from PATH for the model
              # calls only. Login once per machine: docs/bootstrap.md.
              claude-agent.settings.configDir = config.home.sessionVariables.CLAUDE_CONFIG_DIR;
            };
        };
      };

      # Linux: inside the sandbox (packages/sandbox.nix): no sudo, no keys, no
      # Rex, systemd or tailnet. macOS has no sandbox here: the plain binary.
      # opencode's background service holds the sessions: Zed remote, Rex and
      # the TUI all reach the same ones.
      home.packages =
        if pkgs.stdenv.hostPlatform.isLinux then
          let
            inherit (inputs.self.packages.${pkgs.stdenv.hostPlatform.system}) sandbox;
            sandboxed = name: exe: pkgs.writeShellScriptBin name ''exec ${lib.getExe sandbox} ${exe} "$@"'';
          in
          [
            sandbox
            (sandboxed "opencode" (lib.getExe pkgs.opencode))
            (sandboxed "claude" (lib.getExe pkgs.claude-code))
            (sandboxed "vibe" (lib.getExe pkgs.mistral-vibe))
            (sandboxed "vibe-acp" "${pkgs.mistral-vibe}/bin/vibe-acp")
          ]
        else
          [
            pkgs.opencode
            pkgs.claude-code
            pkgs.mistral-vibe
          ];

      # Zed starts this opencode from PATH, on the machine that has the
      # project. Not the one from Zed's registry: a prebuilt binary, which
      # NixOS cannot run and the sandbox does not cover.
      programs.zed-editor.userSettings.agent_servers = {
        opencode = {
          type = "custom";
          command = "opencode";
          args = [ "acp" ];
        };
        # Mistral's own agent: only Mistral's products use the Vibe plan
        # allowance (since 2026-12-01; opencode and aichat use the API
        # allowance). Login once per machine: `vibe --setup`.
        mistral-vibe = {
          type = "custom";
          command = "vibe-acp";
          args = [ ];
        };
      };
    };
}
