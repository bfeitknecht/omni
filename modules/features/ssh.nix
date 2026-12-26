let
  # Known host keys, system-wide: bf and ai, anti and devil.
  knownHosts.programs.ssh.knownHosts = {
    # bf verified the knot host key on 2026-12-17.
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

        enableDefaultConfig = false;

        includes = lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
          "~/.orbstack/ssh/config"
        ];

        settings."*" = {
          ForwardAgent = false;
          AddKeysToAgent = true;
          IdentitiesOnly = true;
          # Older SOS servers need sntrup761.
          KexAlgorithms = "mlkem768x25519-sha256,sntrup761x25519-sha512,sntrup761x25519-sha512@openssh.com";
          ServerAliveInterval = 300;
          ServerAliveCountMax = 12;
        };
      };
    };

  flake.modules.homeManager.user =
    { config, lib, ... }:
    {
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

        settings."tangled.org knot.0xbf.ch" = {
          user = "git";
          identityFile = "~/.ssh/tangled";
        };

        settings."sshportal.sos.ethz.ch".identityFile = "~/.ssh/vsos";
      };
    };
}
