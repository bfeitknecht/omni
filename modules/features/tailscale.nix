{ lib, ... }:
{
  # Tailscale SSH is the way into anti and devil: no key, no sshd, the tailnet
  # policy decides. First start: docs/bootstrap.md. bf only: ai on devil has
  # no way to anti.
  flake.modules.homeManager.user =
    { config, pkgs, ... }:
    {
      home.packages = [ pkgs.tailscale ];

      # Zed remote (devil) and the Rex fallback (ssh://devil) use it. `tailscale nc`
      # reaches the node through tailscaled, so no MagicDNS and no tun device
      # are needed (devil has neither).
      programs.ssh.settings."devil anti" = {
        user = config.home.username;
        proxyCommand = "${lib.getExe pkgs.tailscale} nc %h %p";
      };
    };

  # anti: only tailscaled (launchd daemon) runs Tailscale SSH on macOS, no menu bar icon.
  # First start: docs/bootstrap.md (user-owned node, no tag).
  flake.modules.darwin.tailscale = {
    services.tailscale.enable = true;
    # nix-darwin links /etc/resolver/ts.net into /etc/static; tailscaled
    # writes /etc/resolver itself and refuses the symlink ("openat
    # ts.net: path escapes from parent"), so the DNS setup fails
    environment.etc."resolver/ts.net".enable = lib.mkForce false;
  };

  # devil: no sshd; node `devil`, tag:devil. Kernel networking (tailscale0),
  # state in /var/lib/tailscale. The LAN subnet routes and MagicDNS give devil
  # the cluster API and *.internal (the tailnet policy admits oci:6443, the
  # gateway :443 and AGH :53). First start (serial console, open the link):
  # `sudo tailscale up --ssh --accept-routes --accept-dns --hostname=devil
  # --advertise-tags=tag:devil` (docs/devil-vm.md). Break-glass: the VSOS
  # serial console.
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
