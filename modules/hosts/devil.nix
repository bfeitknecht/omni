{ config, inputs, ... }:
let
  inherit (config) username;
  inherit (config.flake) modules;
in
{
  # See docs/devil.md for the VSOS disk layout, reinstall and serial console.
  hosts.devil.system = "x86_64-linux";

  flake.modules.nixos.devil =
    {
      config,
      pkgs,
      modulesPath,
      ...
    }:
    {
      imports = with modules.nixos; [
        agent
        secrets
        tailscale
        inputs.rex.nixosModules.default
        inputs.disko.nixosModules.disko
        "${modulesPath}/profiles/qemu-guest.nix"
      ];

      # Rex checks the Tailscale identity before it connects a client to
      # the requested account. See docs/ai.md for the SSH fallback.
      services.rex.loginServer =
        let
          bf = "tailscale:bfeitknecht@github";
        in
        {
          enable = true;
          tailscaleServe.enable = true;
          accounts.${username}.principals = [ bf ];
          accounts.ai.principals = [ bf ];
          defaults.${bf} = username;
        };

      documentation = {
        enable = true;
        man.enable = true;
      };

      # The internal CA can issue certificates only for .internal.
      security.pki.certificateFiles = [ ../../certs/internal-ca.crt ];

      # Serve the ai user service on the tailnet port allowed for tag:devil.
      # Retry at boot until tailscaled has an identity. Serve stores routes
      # by hostname. After a rename, reset Serve and restart both Serve units.
      systemd.services.tailscale-serve-opencode = {
        description = "Expose ai's opencode serve via Tailscale Serve on 443";
        after = [ "tailscaled.service" ];
        wants = [ "tailscaled.service" ];
        wantedBy = [ "multi-user.target" ];
        startLimitIntervalSec = 0;
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          Restart = "on-failure";
          RestartSec = 5;
          ExecStart = "${pkgs.tailscale}/bin/tailscale serve --bg --https=443 http://127.0.0.1:49375";
        };
      };

      services.tailscale.port = 41641;
      # the NixOS firewall drops unsolicited UDP to it otherwise
      services.tailscale.openFirewall = true;

      sops.secrets."login/devil".neededForUsers = true;
      users.mutableUsers = false;
      users.users.${username} = {
        # Keep home ownership stable across reinstalls. The ai account uses UID 1001.
        uid = 1000;
        hashedPasswordFile = config.sops.secrets."login/devil".path;
        # the personal Rex server keeps its sessions while bf is logged out
        linger = true;
      };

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

      # VSOS assigns static addresses. Router advertisements supply the IPv6 route.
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

      # Leave memory for tailscaled and recovery shells during large Nix evaluations.
      # Keep the user slice template and limit only UID 1001.
      systemd.slices."user-1001" = {
        overrideStrategy = "asDropin";
        sliceConfig.MemoryMax = "5G";
      };
    };

  flake.modules.homeManager.devil = {
    # The login server and Tailscale SSH both reach this user service.
    services.rex.enable = true;
  };
}
