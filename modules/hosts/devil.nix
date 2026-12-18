{ config, inputs, ... }:
let
  inherit (config) username;
  inherit (config.flake) modules;
in
{
  # devil: a plain NixOS VM on VSOS (SOSETH, Proxmox at ETH): 4 vCPU, 8 GB,
  # 64 GB SSD (sda) + 512 MB swap disk (sdb), UEFI. Since 2026-12-16; the Kata
  # devil on rzbl before it is gone (infra v1.130.0). Accounts, Rex, opencode,
  # Tailscale. Install: nixos-anywhere (docs/devil.md). Break-glass: the VSOS
  # SSH portal (serial console, ttyS0), ssh devil@sshportal.sos.ethz.ch.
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

      # Rex login server: one endpoint for bf's devices,
      # https://<account>@devil.tailac5960.ts.net:7297 (Tailscale Serve). It
      # names the caller through tailscaled and hands the connection to that
      # account's personal server (bf: services.rex below; ai: started on
      # demand). ssh://devil and ssh://ai@devil keep working.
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

      # infra internal CA (name-constrained to .internal): devil reaches
      # *.internal (litellm.internal) like anti does.
      security.pki.certificateFiles = [ ../../certs/internal-ca.crt ];

      # opencode (docs/ai.md): the browser and remote TUIs reach ai's
      # opencode background service (127.0.0.1:49375, features/agent.nix) over
      # Tailscale Serve, no Rex/SSH lag: https://devil.tailac5960.ts.net/ —
      # tailnet only. infra opencode.internal is a redirect to it. Port 443,
      # the port the tailnet ACL already allows to tag:devil (Rex login server
      # uses 7297). Serve state persists in tailscaled; this oneshot just makes
      # sure it is set after a restart. At boot tailscaled is not up yet
      # ("unexpected state: NoState", 2026-12-16): retry until it is.
      # Serve config is per hostname: after a rename, `tailscale serve reset`
      # and restart this unit and rex-tailscale-serve.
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

      # declarative password
      sops.secrets."login/devil".neededForUsers = true;
      users.mutableUsers = false;
      users.users.${username} = {
        # Pinned: /var is not on the PVC, so NixOS allocates uids again at each
        # boot (ai before bf). Unpinned, a restart swapped bf and ai and each
        # owned the other's home (2026-12-07). ai is 1001 (features/agent.nix).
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

      # The agents (ai, uid 1001) get at most 5 of 8 GB. On 2026-12-18 an ai
      # `nix eval` took all RAM and swap; tailscaled starved and devil was
      # off the tailnet until a forced reboot. Over the limit the kernel kills
      # ai's processes only. Drop-in: the systemd template user-.slice stays.
      systemd.slices."user-1001" = {
        overrideStrategy = "asDropin";
        sliceConfig.MemoryMax = "5G";
      };
    };

  flake.modules.homeManager.devil = {
    # Rex personal server for bf (systemd user service). Clients reach it
    # through the login server (above) or over Tailscale SSH (ssh://devil):
    # no own Rex tailnet node (`deviler` is gone since 2026-11-27).
    services.rex.enable = true;
  };
}
