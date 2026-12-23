{ inputs, ... }: {
  # Each account on devil owns its Rex sessions. Clients use the login
  # server over Tailscale Serve. SSH is the fallback.
  flake.modules.homeManager.default = {
    imports = [ inputs.rex.homeManagerModules.default ];

    programs.rex = {
      # Nushell omits Homebrew from PATH. Install the CLI even on macOS.
      enable = true;
      config = ''
        rex.bind("cmd+k", "session.switch")
      '';
    };
  };

  # See docs/ai.md for the account names and SSH fallback.
  flake.modules.homeManager.user =
    { config, lib, ... }:
    {
      programs.rex.config = lib.mkIf (!config.services.rex.enable) ''
        rex.host{ label = "devil", endpoint = "https://bf@devil.tailac5960.ts.net:7297" }
        rex.host{ label = "ai", endpoint = "https://ai@devil.tailac5960.ts.net:7297" }
      '';
    };
}
