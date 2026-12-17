{ config, inputs, ... }:
let
  inherit (config) username;
  inherit (config.flake) modules;
in
{
  # What devil is on any machine: accounts, Rex, opencode, Tailscale. The VSOS
  # VM (`devil`, hosts/devil-vsos.nix) adds the platform.
  flake.modules.nixos.devil-base = { config, pkgs, ... }: {
    imports = with modules.nixos; [
      agent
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

    # bf's mirror timer (below) pushes to GitHub unattended: GitHub's host
    # key is known in advance (api.github.com/meta, ssh_keys)
    programs.ssh.knownHosts."github.com".publicKey =
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";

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
  };

  flake.modules.homeManager.devil =
    { lib, pkgs, ... }:
    let
      # The knot is origin; GitHub is the mirror that runs Actions (GHCR,
      # releases). Fetch over public HTTPS, push with bf's GitHub key. A push
      # to a repo that is still SHA-1 on GitHub fails and the others go on.
      repos = [
        "apex"
        "cv"
        "exhib"
        "finma"
        "glob"
        "infra"
        "omni"
        "spicky"
        "syndicate"
        "thyme"
      ];
      mirror = pkgs.writeShellApplication {
        name = "mirror";
        runtimeInputs = [
          pkgs.git
          pkgs.openssh
        ];
        text = ''
          cache=''${XDG_CACHE_HOME:-$HOME/.cache}/mirror
          status=0
          for repo in ${lib.concatStringsSep " " repos}; do
            dir=$cache/$repo.git
            [ -d "$dir" ] || git init --quiet --bare --object-format=sha1 "$dir"
            refs=('+refs/heads/*:refs/heads/*' '+refs/tags/*:refs/tags/*')
            if git -C "$dir" fetch --quiet --prune "https://knot.0xbf.ch/0xbf.ch/$repo" "''${refs[@]}" &&
              git -C "$dir" push --quiet --prune "git@github.com:bfeitknecht/$repo.git" "''${refs[@]}"; then
              :
            else
              echo "mirror: $repo failed" >&2
              status=1
            fi
          done
          exit "$status"
        '';
      };
    in
    {
      # Rex personal server for bf (systemd user service). Clients reach it
      # through the login server (above) or over Tailscale SSH (ssh://devil):
      # no own Rex tailnet node (`deviler` is gone since 2026-11-27).
      services.rex.enable = true;

      # every 5 minutes, so a release tag reaches GitHub Actions soon
      systemd.user.services.mirror = {
        Unit.Description = "Mirror the knot repos to GitHub";
        Service = {
          Type = "oneshot";
          ExecStart = lib.getExe mirror;
        };
      };
      systemd.user.timers.mirror = {
        Unit.Description = "Mirror the knot repos to GitHub";
        Timer = {
          OnCalendar = "*:0/5";
          Persistent = true;
        };
        Install.WantedBy = [ "timers.target" ];
      };
    };
}
