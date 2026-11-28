{ inputs, config, ... }:
let
  user = config.flake.username;
in
{
  # The coding agents (opencode, Claude Code), one feature for two classes.
  #
  # homeManager.agents, every host: one instruction file (agents.md) and the
  # model providers. No MCP servers on purpose: agents use the CLIs that
  # agents.md names, one way per task.
  flake.modules.homeManager.agents =
    { config, lib, ... }:
    let
      providers = [
        "anthropic"
        "mistral"
        "openrouter"
      ];
    in
    {
      xdg.configFile."opencode/AGENTS.md".source = ./agents.md;
      # Claude Code in ~/.config/claude, not ~/.claude and ~/.claude.json:
      # CLAUDE_CONFIG_DIR moves both (.claude.json goes inside the dir).
      xdg.configFile."claude/CLAUDE.md".source = ./agents.md;
      home.sessionVariables.CLAUDE_CONFIG_DIR = "${config.xdg.configHome}/claude";

      # API keys: sops renders each to a file; opencode reads it at start
      # ({file:...}), so no key sits in an env var a command could print.
      sops.secrets = lib.genAttrs (map (p: "opencode/${p}") providers) (_: { });

      xdg.configFile."opencode/opencode.json".text = builtins.toJSON {
        "$schema" = "https://opencode.ai/config.json";
        providers = lib.genAttrs providers (p: {
          settings.apiKey = "{file:${config.sops.secrets."opencode/${p}".path}}";
        });
      };
    };

  # nixos.agents, the host where the agents run (devil): the binaries, each
  # inside the sandbox (packages/sandbox.nix): no sudo, no keys, no way out
  # to the user's Rex, systemd or the tailnet.
  flake.modules.nixos.agents =
    { lib, pkgs, ... }:
    let
      packages = inputs.self.packages.${pkgs.stdenv.hostPlatform.system};
      sandboxed =
        name: pkg:
        pkgs.writeShellScriptBin name ''exec ${lib.getExe packages.sandbox} ${lib.getExe pkg} "$@"'';
    in
    {
      # Prebuilt Linux binaries (the opencode npm package ships one) expect
      # the standard glibc loader; nix-ld provides it.
      programs.nix-ld.enable = true;

      # claude-code is the only unfree package: opencode's Claude Agent
      # provider runs `claude` from PATH (subscription login: `claude`, /login)
      nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "claude-code";

      # opencode's background service holds the sessions: Zed remote, Rex
      # and the TUI all reach the same ones
      home-manager.users.${user}.home.packages = [
        packages.sandbox
        (sandboxed "claude" pkgs.claude-code)
        (sandboxed "opencode" packages.opencode)
      ];
    };
}
