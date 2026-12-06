{ lib, ... }:
{
  # Tailscale SSH is the way into anti and devil: no key, no sshd, the tailnet
  # policy decides. First start: docs/bootstrap.md. bf only: ai on devil has
  # no way to anti.
  flake.modules.homeManager.user =
    { config, pkgs, ... }:
    {
      home.packages = [ pkgs.tailscale ];

      # Zed remote and Rex (ssh://devil, ssh://anti) use it. `tailscale nc`
      # reaches the node through tailscaled, so no MagicDNS and no tun device
      # are needed (devil has neither).
      programs.ssh.settings."devil anti" = {
        user = config.home.username;
        proxyCommand = "${lib.getExe pkgs.tailscale} nc %h %p";
      };
    };

  # anti: only tailscaled (launchd daemon) runs Tailscale SSH on macOS, no menu bar icon.
  # First start: `sudo tailscale up --ssh --accept-routes --advertise-tags=tag:anti`.
  flake.modules.darwin.tailscale = {
    services.tailscale.enable = true;
    # nix-darwin links /etc/resolver/ts.net into /etc/static; tailscaled
    # writes /etc/resolver itself and refuses the symlink ("openat
    # ts.net: path escapes from parent"), so the DNS setup fails
    environment.etc."resolver/ts.net".enable = lib.mkForce false;
  };

  # devil: no sshd since 2026-11-24; node `devil`, tag:devil.
  # No /dev/net/tun in the Kata VM, so userspace networking; state on the PVC (/nix)
  # so a pod restart keeps the node. First start (from `kubectl exec`, open the
  # link): `sudo tailscale up --ssh --accept-dns=false --hostname=devil
  # --advertise-tags=tag:devil`. Break-glass: kubectl exec.
  flake.modules.nixos.tailscale = {
    services.tailscale = {
      enable = true;
      interfaceName = "userspace-networking";
      extraDaemonFlags = [
        "--state=/nix/var/lib/tailscale/tailscaled.state"
        "--statedir=/nix/var/lib/tailscale"
      ];
      # cluster DNS stays the resolver; MagicDNS is not needed here
      extraSetFlags = [
        "--ssh"
        "--accept-dns=false"
      ];
    };
    systemd.tmpfiles.rules = [ "d /nix/var/lib/tailscale 0700 root root -" ];
  };
}
