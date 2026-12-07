{ inputs, ... }: {
  # Rex (Superlogical): persistent terminal sessions. devil runs a server for
  # each account (bf: hosts/devil.nix turns on services.rex; ai: agent.nix);
  # every other host is a client and reaches devil over Tailscale SSH (the
  # `devil` entry in tailscale.nix). devil reaches no other host.
  flake.modules.homeManager.default = {
    imports = [ inputs.rex.homeManagerModules.default ];

    programs.rex = {
      # the flake's package on every host, macOS too: the `rex` CLI (the
      # darwin release zip has only the binary; the Rex app has no Nix
      # package and no Homebrew cask yet)
      enable = true;
      config = ''
        rex.bind("cmd+k", "session.switch")
      '';
    };
  };

  # the hosts in the Rex app and CLI, on the clients: bf's and ai's servers
  # on devil, through its login server (hosts/devil.nix). Fallback if the
  # login server is down: rex -S ssh://devil, rex -S ssh://ai@devil.
  flake.modules.homeManager.user =
    { config, lib, ... }:
    {
      programs.rex.config = lib.mkIf (!config.services.rex.enable) ''
        rex.host{ label = "devil", endpoint = "https://bf@devil.tailac5960.ts.net:7297" }
        rex.host{ label = "ai", endpoint = "https://ai@devil.tailac5960.ts.net:7297" }
      '';
    };
}
