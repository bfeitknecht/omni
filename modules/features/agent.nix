{ config, ... }:
let
  inherit (config.flake) modules;
  aiSopsFile = ../../secrets/ai.sops.yaml;

  # ai on the forges (docs/ai.md): the GitHub machine user pushes and signs.
  # Forgejo is SSO only and mirrors GitHub, so ai only reads there (tea).
  github = {
    user = "knechtian";
    # gh api users/knechtian --jq .id
    id = 365181190;
    owner = "bfeitknecht";
  };
  forgejo = {
    host = "git.0xbf.ch";
    user = "ai";
  };
  # phase 2 (push, signing, forge logins) turns on with ai's public keys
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
      # pinned, bf is 1000 (hosts/devil.nix: devil allocates uids at each boot)
      uid = 1001;
      # the same login shell as bf (system/linux.nix): zsh, then the HM shell setup
      shell = pkgs.zsh;
      # its Rex server and long-running agents keep running while nobody is
      # logged in
      linger = true;
    };
    # ai pushes over SSH, unattended: GitHub's host key is known in advance
    # (api.github.com/meta, ssh_keys)
    programs.ssh.knownHosts."github.com".publicKey =
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";
    # the Tangled knot (infra applications/knot, /data/ssh_host_key; seen 2026-12-17)
    programs.ssh.knownHosts."knot.0xbf.ch".publicKey =
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBxKtMUCcwJlKyw714Xdnw9XfgBb4Hawn7ta4SnbvxjV";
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
      email = "${toString github.id}+${github.user}@users.noreply.github.com";

      forgeConfig = {
        assertions = [
          {
            assertion = github.id != null;
            message = "agent.nix: set github.id (gh api users/${github.user} --jq .id)";
          }
        ];

        # one key to push, one to sign; the private halves from ai.sops.yaml
        sops.secrets = {
          "ssh/push".path = "${home}/.ssh/push";
          "ssh/signing".path = "${home}/.ssh/signing";
          "github/token" = { };
          "forgejo/token" = { };
        };
        home.file = {
          ".ssh/push.pub".source = ./ai/push.pub;
          ".ssh/signing.pub".source = ./ai/signing.pub;
        };

        programs.ssh.settings."github.com" = {
          user = "git";
          identityFile = "~/.ssh/push";
        };
        # origin of the SHA-256 repos; the same key is on bf's Tangled profile
        programs.ssh.settings."knot.0xbf.ch" = {
          user = "git";
          identityFile = "~/.ssh/push";
          identitiesOnly = true;
        };

        # every commit and tag signed with the SSH key: "Verified" on GitHub
        # (signing key of knechtian)
        programs.git.settings = {
          user = {
            name = github.user;
            inherit email;
            signingkey = config.sops.secrets."ssh/signing".path;
          };
          gpg.format = "ssh";
          gpg.ssh.allowedSignersFile = "${config.xdg.configHome}/git/allowed_signers";
          commit.gpgsign = true;
          tag.gpgsign = true;
        };
        xdg.configFile."git/allowed_signers".text = "${email} ${builtins.readFile ./ai/signing.pub}";

        # gh and tea (read only) logins from the tokens; the files hold them,
        # no env var
        sops.templates = {
          "gh-hosts" = {
            path = "${config.xdg.configHome}/gh/hosts.yml";
            content = ''
              github.com:
                user: ${github.user}
                oauth_token: ${config.sops.placeholder."github/token"}
                git_protocol: ssh
            '';
          };
          "tea-config" = {
            path = "${config.xdg.configHome}/tea/config.yml";
            content = ''
              logins:
                - name: ${forgejo.host}
                  url: https://${forgejo.host}
                  token: ${config.sops.placeholder."forgejo/token"}
                  default: true
                  user: ${forgejo.user}
                  ssh_host: ${forgejo.host}
            '';
          };
        };
      };

      # kubectl as ai (infra applications/devil/rbac.yaml): context `view`
      # (default) with the long-lived token of ServiceAccount ai; context
      # `admin` with a short ai-admin token that bf hands over (`agent kube admin`)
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
            # docs/ai.md: start the managed background service
            # (127.0.0.1:49375, API + web UI) at boot (linger), so the
            # browser finds it before any CLI ran. One server for CLI, Zed,
            # browser and remote TUI: same sessions, live, one stored
            # password (`opencode service set password`). A separate
            # `opencode serve` makes a new password at each start.
            # Tailscale Serve is the one way in (hosts/devil.nix).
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

  # bf turns ai's push access on and off per repository: `agent allow omni`,
  # `agent revoke omni`. On devil, allow also accepts the GitHub invitation
  # as ai and clones the repository to /home/ai/Projects.
  flake.modules.homeManager.user.programs.nushell.extraConfig = ''
    # give ai push access to a GitHub repository
    def "agent allow" [repo: string] {
      ^gh api -X PUT $"repos/${github.owner}/($repo)/collaborators/${github.user}" -f permission=push | ignore
      if ("/home/ai" | path exists) {
        let ids = (^sudo -iu ai gh api user/repository_invitations | from json | where repository.full_name == $"${github.owner}/($repo)" | get id)
        for id in $ids { ^sudo -iu ai gh api -X PATCH $"user/repository_invitations/($id)" | ignore }
        let dir = $"/home/ai/Projects/($repo)"
        if (^sudo -iu ai test -e $dir | complete).exit_code != 0 {
          ^sudo -iu ai git clone -q $"git@github.com:${github.owner}/($repo).git" $dir
        }
      } else {
        print "accept the invitation on devil: agent allow again there, or sudo -iu ai gh api user/repository_invitations"
      }
    }

    # one-time link (5 min) that signs this browser in to ai's opencode on devil
    def "agent pair" [] {
      let cmd = [opencode pair --url https://devil.tailac5960.ts.net]
      if ("/home/ai" | path exists) { ^sudo -iu ai ...$cmd } else { ^ssh ai@devil ...$cmd }
    }

    # take ai's access to a repository away again
    def "agent revoke" [repo: string] {
      ^gh api -X DELETE $"repos/${github.owner}/($repo)/collaborators/${github.user}" | ignore
    }

    # cluster-admin for ai for 8 h (on anti, with infra's kubeconfig): ai then
    # runs kubectl --context admin
    # Rex carries it: the Rex login server lets bf's devices act as ai (host
    # label `ai`). `ssh ai@devil` works too (tailnet policy, since 2026-12).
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
