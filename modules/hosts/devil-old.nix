{ config, ... }:
let
  inherit (config.flake) modules;
  inherit (config.hosts.devil-old) system;
in
{
  # The Kata devil on rzbl, until devil (the VSOS VM, hosts/devil-vsos.nix) has
  # taken over (docs/devil-vm.md). No switches here any more; this file, infra
  # applications/devil and features/kata.nix go after the move.
  hosts.devil-old.system = "x86_64-linux";

  # rootfs tarball for `docker import` (infra applications/devil image)
  flake.packages.${system}.devil-old =
    config.flake.nixosConfigurations.devil-old.config.system.build.tarball;

  flake.modules.nixos.devil-old =
    { lib, ... }:
    {
      imports = [
        modules.nixos.devil-base
        modules.nixos.kata
      ];
      # the running machine is still called devil (no switch until it is gone)
      networking.hostName = lib.mkForce "devil";
      # Direct tailnet path on the LAN. In the pod, tailscaled knows only its pod
      # IP, and the Zyxel does not hairpin, so LAN peers (anti) went via DERP
      # (fra, ~35 ms). infra maps hostPort 41641/udp on rzbl to this port, and
      # tailscaled offers that address as an extra endpoint. The IP follows the
      # Deployment's nodeSelector (rzbl, 10.10.20.11): change both together.
      systemd.services.tailscaled.environment.TS_DEBUG_PRETENDPOINT = "10.10.20.11:41641";
    };

  flake.modules.homeManager.devil-old = modules.homeManager.devil;
}
