{ config, ... }:
let
  inherit (config.flake) modules;
  uid = 1001;
  kube = {
    cluster = "infra";
    server = "https://100.73.186.19:6443";
  };
in
{
  flake.modules.nixos.agent = { pkgs, ... }: {
    users.users.ai = {
      inherit uid;
      isNormalUser = true;
      shell = pkgs.zsh;
      linger = true;
    };
    # Stop the largest process before memory runs out. A MemoryMax limit for ai
    # froze the account for hours: the kernel reloaded program code and killed nothing.
    services.earlyoom = {
      enable = true;
      extraArgs = [
        "--avoid"
        "^(rex|tailscaled|\\.tailscaled-wra|\\.opencode-wrapp)$"
      ];
    };
    home-manager.users.ai.imports = [
      modules.homeManager.default
      modules.homeManager.agent
    ];
  };

  flake.modules.homeManager.agent =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      home = config.home.homeDirectory;
      email = "io@0xbf.ch";
      # bf approves a link in authentik. The token ends after 8 hours (deploy) or 1 hour (admin).
      login = client: {
        name = client;
        user.exec = {
          apiVersion = "client.authentication.k8s.io/v1";
          command = lib.getExe pkgs.kubelogin-oidc;
          args = [
            "get-token"
            "--grant-type=device-code"
            "--skip-open-browser"
            "--oidc-issuer-url=https://auth.0xbf.ch/application/o/${client}/"
            "--oidc-client-id=${client}"
            "--token-cache-dir=${config.xdg.cacheHome}/kube/login"
          ];
          interactiveMode = "Never";
        };
      };
    in
    {
      imports = [ modules.homeManager.opencode ];

      sops.defaultSopsFile = ../../secrets/ai.sops.yaml;
      sops.secrets = {
        "ssh/push".path = "${home}/.ssh/push";
        "ssh/signing".path = "${home}/.ssh/signing";
        "github/token" = { };
        "kube/token" = { };
      };
      home.file = {
        ".ssh/push.pub".source = ./ai/push.pub;
        ".ssh/signing.pub".source = ./ai/signing.pub;
      };

      programs.ssh.settings."knot.0xbf.ch github.com" = {
        user = "git";
        identityFile = "~/.ssh/push";
      };

      programs.git.settings = {
        user = {
          name = "Basil Feitknecht";
          inherit email;
          signingkey = config.sops.secrets."ssh/signing".path;
        };
        gpg.format = "ssh";
        gpg.ssh.allowedSignersFile = "${config.xdg.configHome}/git/allowed_signers";
        commit.gpgsign = true;
        tag.gpgsign = true;
      };
      xdg.configFile."git/allowed_signers".text = "${email} ${builtins.readFile ./ai/signing.pub}";

      sops.templates."gh-hosts" = {
        path = "${config.xdg.configHome}/gh/hosts.yml";
        content = ''
          github.com:
            user: bfeitknecht
            oauth_token: ${config.sops.placeholder."github/token"}
            git_protocol: ssh
        '';
      };

      home.packages = [
        pkgs.kn
        pkgs.kubectl
      ];
      sops.templates.kubeconfig = {
        path = config.home.sessionVariables.KUBECONFIG;
        content = builtins.toJSON {
          apiVersion = "v1";
          kind = "Config";
          clusters = [
            {
              name = kube.cluster;
              cluster = {
                inherit (kube) server;
                certificate-authority = "${./ai/kube-ca.crt}";
              };
            }
          ];
          users = [
            {
              name = "ai";
              user.token = config.sops.placeholder."kube/token";
            }
            (login "kube-deploy")
            (login "kube-admin")
          ];
          contexts = [
            {
              name = "view";
              context = {
                inherit (kube) cluster;
                user = "ai";
              };
            }
            {
              name = "deploy";
              context = {
                inherit (kube) cluster;
                user = "kube-deploy";
                namespace = "whimsy";
              };
            }
            {
              name = "admin";
              context = {
                inherit (kube) cluster;
                user = "kube-admin";
              };
            }
          ];
          current-context = "view";
        };
      };

      systemd.user.services.opencode-serve = {
        Unit = {
          Description = "OpenCode for ai";
          After = [ "sops-nix.service" ];
          Requires = [ "sops-nix.service" ];
        };
        Service = {
          Type = "oneshot";
          RemainAfterExit = true;
          # Tailscale Serve forwards to this port. Without it, OpenCode takes a random one.
          ExecStartPre = "${lib.getExe pkgs.opencode} service set port 49375";
          ExecStart = "${lib.getExe pkgs.opencode} service start";
        };
        Install.WantedBy = [ "default.target" ];
      };
    };

  flake.modules.homeManager.user.programs.nushell.extraConfig = ''
    def "agent history" [] {
      let history = (^sudo -iu ai nu -n ${./ai/history.nu} | from json)
      # Atuin returns status 1 and [] when there are no matches.
      let result = (^atuin search --filter-mode global --author opencode --style json -- "" | complete)
      if $result.exit_code != 0 and ($result.stdout | str trim) != "[]" {
        error make {msg: $result.stderr}
      }
      let saved = ($result.stdout | from json | each {|entry| $entry.command })
      mut count = 0
      for cmd in $history {
        if ($cmd | describe) != "string" or ($cmd | is-empty) or $cmd in $saved { continue }
        # Pass command text as data. Keep it out of the process arguments.
        let id = (with-env { ATUIN_COMMAND_LINE: $cmd } {
          ^atuin history start --author opencode --author-kind agent --command-from-env | str trim
        })
        if ($id | is-not-empty) {
          ^atuin history end --exit 0 $id
          $count += 1
        }
      }
      print $"Imported ($count) OpenCode commands"
      ^atuin sync
    }

    def "agent pair" [] {
      let cmd = [opencode pair --url https://devil.tailac5960.ts.net]
      if ("/home/ai" | path exists) { ^sudo -iu ai ...$cmd } else { ^ssh ai@devil ...$cmd }
    }
  '';
}
