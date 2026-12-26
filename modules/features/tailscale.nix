{ lib, ... }:
{
  flake.modules.homeManager.user =
    { config, pkgs, ... }:
    {
      home.packages = [ pkgs.tailscale ];

      # Zed and the Rex SSH fallback use tailscaled for name resolution.
      programs.ssh.settings."devil anti" = {
        user = config.home.username;
        proxyCommand = "${lib.getExe pkgs.tailscale} nc %h %p";
      };
    };

  flake.modules.darwin.tailscale = {
    services.tailscale.enable = true;
    # tailscaled must write this file and refuses a symlink into /etc/static.
    environment.etc."resolver/ts.net".enable = lib.mkForce false;
  };

  flake.modules.nixos.tailscale = {
    services.tailscale = {
      enable = true;
      extraSetFlags = [
        "--ssh"
        "--accept-routes"
        "--accept-dns"
      ];
    };
  };
}
