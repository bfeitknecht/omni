{ inputs, config, ... }:
let
  user = config.flake.username;
in
{
  # The coding agents on a NixOS host (devil): opencode and Claude Code as
  # the user, each inside agent-sandbox (packages/agent-sandbox.nix): no
  # sudo, no keys, no way out to the user's Rex, systemd or the tailnet.
  # Their instructions and model keys are the home feature
  # (features/home/agents.nix).
  flake.modules.nixos.agents =
    { lib, pkgs, ... }:
    let
      packages = inputs.self.packages.${pkgs.stdenv.hostPlatform.system};
      sandbox = packages.agent-sandbox;
      sandboxed =
        name: pkg: pkgs.writeShellScriptBin name ''exec ${lib.getExe sandbox} ${lib.getExe pkg} "$@"'';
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
        sandbox
        (sandboxed "claude" pkgs.claude-code)
        (sandboxed "opencode" packages.opencode)
      ];
    };
}
