{ config, ... }:
let
  inherit (config.flake) modules;
  aiSopsFile = ../../secrets/ai.sops.yaml;

  # The ai account uses its own SSH keys. The commit address links
  # commits to bf on both forges. See docs/ai.md for access.
  committer = {
    name = "Basil Feitknecht";
    email = "io@0xbf.ch";
  };
  # Enable forge access only when the public keys exist.
  forges = builtins.pathExists ./ai/signing.pub;
  # the cluster (infra): API on oci's tailnet address; CA from the ConfigMap
  # kube-root-ca.crt
  kube = {
    cluster = "infra";
    server = "https://100.73.186.19:6443";
  };
in
{
  # ai: the account of the coding agents on devil. Its own home, keys, tokens
  # and Rex server; no sudo, no access to bf's home, no way to anti. bf and
  # bf's devices reach it through the Rex login server (host `ai`).
  flake.modules.nixos.agent = { pkgs, ... }: {
    users.users.ai = {
      isNormalUser = true;
      # Keep this UID in sync with the memory limit in hosts/devil.nix.
      uid = 1001;
      shell = pkgs.zsh;
      # Keep sessions alive after logout.
      linger = true;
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
      inherit (committer) email;

      forgeConfig = {
        # one key to push, one to sign; the private halves from ai.sops.yaml
        sops.secrets = {
          "ssh/push".path = "${home}/.ssh/push";
          "ssh/signing".path = "${home}/.ssh/signing";
          "github/token" = { };
        };
        home.file = {
          ".ssh/push.pub".source = ./ai/push.pub;
          ".ssh/signing.pub".source = ./ai/signing.pub;
        };

        # the knot repos; the key is on bf's Tangled profile
        programs.ssh.settings."knot.0xbf.ch" = {
          user = "git";
          identityFile = "~/.ssh/push";
          identitiesOnly = true;
        };
        # the GitHub repos; the key is an authentication key on bf's GitHub
        # profile, so it pushes to every repo of bf
        programs.ssh.settings."github.com" = {
          user = "git";
          identityFile = "~/.ssh/push";
          identitiesOnly = true;
        };

        # every commit and tag signed with ai's SSH key; "Verified" needs the
        # key as a signing key on bf's GitHub and Tangled profiles
        programs.git.settings = {
          user = {
            inherit (committer) name;
            inherit email;
            signingkey = config.sops.secrets."ssh/signing".path;
          };
          gpg.format = "ssh";
          gpg.ssh.allowedSignersFile = "${config.xdg.configHome}/git/allowed_signers";
          commit.gpgsign = true;
          tag.gpgsign = true;
        };
        xdg.configFile."git/allowed_signers".text = "${email} ${builtins.readFile ./ai/signing.pub}";

        # gh uses a file token for API calls as bf. Clones use the SSH push key.
        sops.templates."gh-hosts" = {
          path = "${config.xdg.configHome}/gh/hosts.yml";
          content = ''
            github.com:
              user: bfeitknecht
              oauth_token: ${config.sops.placeholder."github/token"}
              git_protocol: ssh
          '';
        };
      };

      # The default view context can patch workloads. See docs/ai.md for
      # the exact grants and the temporary admin context.
      kubeConfig = {
        home.packages = [ pkgs.kubectl ];
        sops.secrets."kube/token" = { };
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
              {
                name = "ai-admin";
                user.tokenFile = "${config.xdg.configHome}/kube/admin-token";
              }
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
                name = "admin";
                context = {
                  inherit (kube) cluster;
                  user = "ai-admin";
                };
              }
            ];
            current-context = "view";
          };
        };
      };
    in
    {
      imports = [ modules.homeManager.opencode ];

      # Rex: ai's personal server, started by the first `rex` command
      # (also over ssh://ai@devil). No hosts: it reaches no other machine.

      config = lib.mkMerge (
        [
          {
            # its own sops file, encrypted to ai's age key and to bf's: declared
            # once it exists (secrets/README.md)
            sops.defaultSopsFile = lib.mkIf (builtins.pathExists aiSopsFile) aiSopsFile;
          }
          {
            # Keep Go tools small even outside agent-check.
            home.sessionVariables = {
              GOMEMLIMIT = "1500MiB";
              GOMAXPROCS = "2";
            };

            # A fixed scope name excludes concurrent checks across sessions.
            home.packages = [
              (pkgs.writeShellApplication {
                name = "agent-check";
                text = ''
                  export GOMEMLIMIT=1500MiB GOMAXPROCS=2
                  exec ${pkgs.systemd}/bin/systemd-run --user --scope --unit=agent-check \
                    --collect -p MemoryMax=2500M -p MemorySwapMax=0 -p CPUQuota=200% -- "$@"
                '';
              })
            ];

            # Start the shared service before the first CLI session. A separate
            # `opencode serve` would generate a new password on every start.
            # See docs/ai.md for pairing and hosts/devil.nix for Tailscale Serve.
            systemd.user.services.opencode-serve = {
              Unit = {
                Description = "opencode background service (port 49375)";
                After = [ "network.target" ];
              };
              Service = {
                Type = "oneshot";
                RemainAfterExit = true;
                ExecStart = "${lib.getExe pkgs.opencode} service start";
              };
              Install.WantedBy = [ "default.target" ];
            };
          }
        ]
        ++ lib.optional forges forgeConfig
        ++ lib.optional (builtins.pathExists ./ai/kube-ca.crt) kubeConfig
      );
    };

  flake.modules.homeManager.user.programs.nushell.extraConfig = ''
    # one-time link (5 min) that signs this browser in to ai's opencode on devil
    def "agent pair" [] {
      let cmd = [opencode pair --url https://devil.tailac5960.ts.net]
      if ("/home/ai" | path exists) { ^sudo -iu ai ...$cmd } else { ^ssh ai@devil ...$cmd }
    }

    # Transfer temporary admin access from anti through the ai Rex server.
    def "agent kube admin" [] {
      let infra = ($env.HOME | path join Projects infra)
      let f = (mktemp)
      ^chmod 600 $f
      ^direnv exec $infra kubectl --kubeconfig ($infra | path join kubeconfig) -n devil create token ai-admin --duration 8h
        | save -f $f
      ^rex --server https://ai@devil.tailac5960.ts.net:7297 cp $f :.config/kube/admin-token
      rm $f
    }
  '';
}
