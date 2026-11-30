{ inputs, config, ... }:
let
  user = config.flake.username;
in
{
  # opencode is the one coding agent (pkgs.opencode). Zed reaches it over ACP, aichat
  # (tools.nix) is the one-off CLI. No MCP servers: the agent uses the CLIs agents.md names.
  flake.modules.homeManager.agents =
    { config, lib, ... }:
    let
      providers = [
        "anthropic" # the spare key, from sops; the claude plan is an OAuth login
        "mistral" # the Vibe sign-in key
        "openrouter"
      ];
    in
    {
      xdg.configFile."opencode/AGENTS.md".source = ./agents.md;

      # sops renders each key to a file; opencode reads it at start
      # ({file:...}), so no key sits in an env var a command could print.
      sops.secrets = lib.genAttrs (map (p: "opencode/${p}") providers) (_: { });

      xdg.configFile."opencode/opencode.json".text = builtins.toJSON {
        "$schema" = "https://opencode.ai/config.json";
        providers = lib.genAttrs providers (p: {
          settings.apiKey = "{file:${config.sops.secrets."opencode/${p}".path}}";
        });
      };
    };

  # darwin.agents (anti): the binary, plain -- macOS has no sandbox here.
  flake.modules.darwin.agents = { pkgs, ... }: {
    home-manager.users.${user}.home.packages = [ pkgs.opencode ];
  };

  # nixos.agents (devil): the binary inside the sandbox
  # (packages/sandbox.nix): no sudo, no keys, no Rex, systemd or tailnet.
  flake.modules.nixos.agents =
    { lib, pkgs, ... }:
    let
      sandbox = inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.sandbox;
    in
    {
      # the background service holds the sessions: Zed remote, Rex and the
      # TUI all reach the same ones
      home-manager.users.${user}.home.packages = [
        sandbox
        (pkgs.writeShellScriptBin "opencode" ''exec ${lib.getExe sandbox} ${lib.getExe pkgs.opencode} "$@"'')
      ];
    };
}
