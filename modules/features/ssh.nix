{
  flake.modules.homeManager.default =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      # one ed25519 key per service; the private halves live in
      # secrets/secrets.sops.yaml, the public halves ride along for pasting
      # into services. sops-nix owns these paths after activation. Declared
      # only once that file exists (and is tracked), so machines without
      # secrets yet keep switching.
      sops.secrets =
        lib.genAttrs
          (lib.concatMap
            (service: [
              "ssh/${service}"
              "ssh/${service}.pub"
            ])
            [
              "github"
              "forgejo"
              "tangled"
              "sos"
            ]
          )
          (name: {
            path = "${config.home.homeDirectory}/.${name}";
          });

      programs.ssh = {
        enable = true;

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
          ServerAliveInterval = 300;
          ServerAliveCountMax = 12;
        };

        settings."github.com" = {
          user = "git";
          identityFile = "~/.ssh/github";
        };

        settings."git.0xbf.ch" = {
          user = "git";
          identityFile = "~/.ssh/forgejo";
        };

        settings."git.sos.ethz.ch" = {
          user = "git";
          identityFile = "~/.ssh/sos";
        };

        settings."tangled.org" = {
          user = "git";
          identityFile = "~/.ssh/tangled";
        };
      };
    };
}
