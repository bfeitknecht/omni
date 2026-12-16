{ config, inputs, ... }:
let
  inherit (config.flake) modules;
in
{
  # devil as a plain NixOS VM on VSOS (SOSETH, Proxmox at ETH): 4 vCPU, 8 GB,
  # 64 GB SSD (sda) + 512 MB swap disk (sdb), UEFI. The Kata devil on rzbl is
  # devil-old (hosts/devil-old.nix) until the move is done.
  # Install: nixos-anywhere (docs/devil-vm.md). Break-glass: the VSOS SSH
  # portal (serial console, ttyS0), ssh <vm>@sshportal.sos.ethz.ch.
  hosts.devil.system = "x86_64-linux";

  flake.modules.nixos.devil =
    {
      lib,
      modulesPath,
      ...
    }:
    {
      imports = [
        modules.nixos.devil-base
        inputs.disko.nixosModules.disko
        "${modulesPath}/profiles/qemu-guest.nix"
      ];

      # Proxmox VirtIO SCSI disks, serial console for the SSH portal
      boot.initrd.availableKernelModules = [
        "virtio_pci"
        "virtio_scsi"
        "sd_mod"
        "sr_mod"
      ];
      boot.kernelParams = [
        "console=tty0"
        "console=ttyS0,115200"
      ];
      boot.loader.systemd-boot.enable = true;
      boot.loader.efi.canTouchEfiVariables = true;
      services.qemuGuest.enable = true;

      disko.devices.disk = {
        main = {
          device = "/dev/sda";
          type = "disk";
          content = {
            type = "gpt";
            partitions = {
              ESP = {
                size = "512M";
                type = "EF00";
                content = {
                  type = "filesystem";
                  format = "vfat";
                  mountpoint = "/boot";
                  mountOptions = [ "umask=0077" ];
                };
              };
              root = {
                size = "100%";
                content = {
                  type = "filesystem";
                  format = "ext4";
                  mountpoint = "/";
                };
              };
            };
          };
        };
        swap = {
          device = "/dev/sdb";
          type = "disk";
          content = {
            type = "gpt";
            partitions.swap = {
              size = "100%";
              content.type = "swap";
            };
          };
        };
      };

      # Static addresses from VSOS (cloud-init on the Debian image, 2026-12-16).
      # One NIC; the default IPv6 route comes from router advertisements.
      networking.useDHCP = false;
      networking.useNetworkd = true;
      systemd.network.networks."10-uplink" = {
        matchConfig.Name = "en* eth*";
        address = [
          "192.33.91.34/24"
          "2001:67c:10ec:49c3::8b/118"
        ];
        gateway = [ "192.33.91.1" ];
        networkConfig.IPv6AcceptRA = true;
        # ETH resolvers
        dns = [
          "129.132.98.12"
          "129.132.250.2"
        ];
      };
      services.resolved.enable = true;

      # Real tun device here (the Kata container had none): kernel networking,
      # state in /var/lib/tailscale, the LAN subnet routes (litellm.internal and
      # the other *.internal names through the gateway) and MagicDNS.
      services.tailscale = {
        interfaceName = lib.mkForce "tailscale0";
        extraDaemonFlags = lib.mkForce [ ];
        extraSetFlags = lib.mkForce [
          "--ssh"
          "--accept-routes"
          "--accept-dns"
        ];
      };

      # No sshd: Tailscale SSH and the serial console are the ways in.
      services.openssh.enable = false;
      networking.firewall.enable = true;

      # 64 GB holds /nix, /home and builds: keep the store small.
      nix.gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 7d";
      };
      nix.settings.auto-optimise-store = true;

    };

}
