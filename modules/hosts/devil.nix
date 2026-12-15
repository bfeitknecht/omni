{ config, inputs, ... }:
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

  flake.modules.nixos.devil = { config, pkgs, ... }: {
    imports = with modules.nixos; [
      agent
      kata
      secrets
      tailscale
      inputs.rex.nixosModules.default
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
    # sure it is set after a restart.
    systemd.services.tailscale-serve-opencode = {
      description = "Expose ai's opencode serve via Tailscale Serve on 443";
      after = [ "tailscaled.service" ];
      wants = [ "tailscaled.service" ];
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = "${pkgs.tailscale}/bin/tailscale serve --bg --https=443 http://127.0.0.1:49375";
      };
    };

    # Direct tailnet path on the LAN. In the pod, tailscaled knows only its pod
    # IP, and the Zyxel does not hairpin, so LAN peers (anti) went via DERP
    # (fra, ~35 ms). infra maps hostPort 41641/udp on rzbl to this port, and
    # tailscaled offers that address as an extra endpoint. The IP follows the
    # Deployment's nodeSelector (rzbl, 10.10.20.11): change both together.
    services.tailscale.port = 41641;
    # the NixOS firewall drops unsolicited UDP to it otherwise
    services.tailscale.openFirewall = true;
    systemd.services.tailscaled.environment.TS_DEBUG_PRETENDPOINT = "10.10.20.11:41641";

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
  };

  flake.modules.homeManager.devil = {
    # Rex personal server for bf (systemd user service). Clients reach it
    # through the login server (above) or over Tailscale SSH (ssh://devil):
    # no own Rex tailnet node (`deviler` is gone since 2026-11-27).
    services.rex.enable = true;
  };
}
