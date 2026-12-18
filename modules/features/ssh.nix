let
  # Known host keys, system-wide: bf and ai, anti and devil.
  knownHosts.programs.ssh.knownHosts = {
    # The Tangled knot, origin of the SHA-256 repos (infra applications/knot,
    # /data/ssh_host_key; SHA256:yDjfzAh67p9+ESiLosC9FsPbBdeKtUfMCo7htczhgnY,
    # confirmed by bf 2026-12-17).
    "knot.0xbf.ch".publicKey =
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBxKtMUCcwJlKyw714Xdnw9XfgBb4Hawn7ta4SnbvxjV";
    # GitHub (api.github.com/meta; SHA256:+DiY3wvvV6TuJJhbpZisF/zLDA0zPMSvHdkr4UvCOqU,
    # checked 2026-12-18).
    "github.com".publicKey =
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";
  };
in
{
  flake.modules.nixos.default = knownHosts;
  flake.modules.darwin.default = knownHosts;

  flake.modules.homeManager.default =
    { lib, pkgs, ... }:
    {
      programs.ssh = {
        enable = true;
        # Nix OpenSSH: the macOS ssh (10.3p1) cannot use mldsa44-ed25519 keys
        package = pkgs.openssh;

        # HM's built-in Host * defaults are deprecated; we declare everything
        # we want explicitly below
        enableDefaultConfig = false;

        includes = lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
          "~/.orbstack/ssh/config"
        ];

        # global defaults; with per-service keys, IdentitiesOnly is the policy.
        # capitalized names: they must override HM's defaults for these exact
        # keys (ssh_config is first-match-wins, duplicates would lose)
        settings."*" = {
          # no agent forwarding, not even to devil: there the coding agents
          # could use the Mac's keys. devil has its own keys (sops).
          ForwardAgent = false;
          AddKeysToAgent = true;
          IdentitiesOnly = true;
          # post-quantum key exchange only: a recorded session stays secret
          # against a future quantum computer. ML-KEM first (NSA CNSA 2.0);
          # sntrup761 for servers before OpenSSH 9.9 (git.sos.ethz.ch). All
          # hosts below and Tailscale SSH (x/crypto) offer one of them. A
          # server without PQ fails with "no matching key exchange method".
          KexAlgorithms = "mlkem768x25519-sha256,sntrup761x25519-sha512,sntrup761x25519-sha512@openssh.com";
          ServerAliveInterval = 300;
          ServerAliveCountMax = 12;
        };
      };
    };

  flake.modules.homeManager.user =
    { config, lib, ... }:
    {
      # one key per service: mldsa44-ed25519 (post-quantum) for Tangled,
      # Ed25519 where the server has no PQ key type (GitHub hangs on them;
      # git.sos.ethz.ch runs OpenSSH 9.2). The private halves live in
      # secrets/secrets.sops.yaml, the public halves ride along for pasting
      # into services. sops-nix owns these paths after activation.
      sops.secrets =
        lib.genAttrs
          (lib.concatMap
            (service: [
              "ssh/${service}"
              "ssh/${service}.pub"
            ])
            [
              "github"
              "tangled"
              "sos"
              "vsos"
            ]
          )
          (name: {
            path = "${config.home.homeDirectory}/.${name}";
          });

      programs.ssh = {
        settings."github.com" = {
          user = "git";
          identityFile = "~/.ssh/github";
        };

        settings."git.sos.ethz.ch" = {
          user = "git";
          identityFile = "~/.ssh/sos";
        };

        settings."tangled.org" = {
          user = "git";
          identityFile = "~/.ssh/tangled";
        };

        # own knot, origin of bf's repos; the key must be on the Tangled profile
        settings."knot.0xbf.ch" = {
          user = "git";
          identityFile = "~/.ssh/tangled";
        };

        # VSOS SSH portal: serial console of devil (`ssh devil@sshportal.sos.ethz.ch`),
        # the break-glass when Tailscale on devil is down. The key is registered
        # in vmwiz.
        settings."sshportal.sos.ethz.ch" = {
          identityFile = "~/.ssh/vsos";
          identitiesOnly = true;
        };
      };
    };
}
