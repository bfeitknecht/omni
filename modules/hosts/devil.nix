{ config, ... }:
let
  inherit (config) username;
  inherit (config.flake) modules;
  inherit (config.hosts.devil) system;
in
{
  # x86_64-linux since 2026-11-23: devil moved to rzbl (amd64 Blade). Kata
  # VMs on rbpi (arm64 Pi) wedged within minutes and left orphan qemus that
  # poisoned the node; amd64 KVM on rzbl is stable.
  hosts.devil.system = "x86_64-linux";

  # rootfs tarball for `docker import`. docker-container profile ships /init,
  # registers store db at boot and keeps /init fresh across in-container switches
  flake.packages.${system}.devil = config.flake.nixosConfigurations.devil.config.system.build.tarball;

  flake.modules.nixos.devil = { config, ... }: {
    imports = with modules.nixos; [
      agent
      kata
      secrets
      tailscale
    ];

    documentation = {
      enable = true;
      man.enable = true;
    };

    # declarative password
    sops.secrets."login/devil".neededForUsers = true;
    users.mutableUsers = false;
    users.users.${username} = {
      hashedPasswordFile = config.sops.secrets."login/devil".path;
      # the personal Rex server keeps its sessions while bf is logged out
      linger = true;
    };
  };

  flake.modules.homeManager.devil = {
    imports = [ modules.homeManager.kata ];

    # Rex personal server for bf (systemd user service). Clients come in
    # over Tailscale SSH only (ssh://devil): no own Rex tailnet node
    # (`deviler` is gone since 2026-11-27).
    services.rex.enable = true;
  };
}
