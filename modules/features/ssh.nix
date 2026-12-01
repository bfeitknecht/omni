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

        # Forgejo SSH on the clean 22 (Traefik gitssh, infra v1.42.0). The
        # SSH TUIs (apex, browsh) ride the mux on 2222.
        settings."git.0xbf.ch" = {
          user = "git";
          identityFile = "~/.ssh/forgejo";
        };

        # The SSH TUI mux (sshpiper on 2222): user bf gets the owner route
        # with a key it trusts (infra sshmux pipes.yaml: the keys of
        # github.com/bfeitknecht.keys). Without an identity here,
        # IdentitiesOnly offers none and the mux asks for a password.
        settings."0xbf.ch" = {
          port = 2222;
          identityFile = "~/.ssh/github";
        };

        settings."tangled.org" = {
          user = "git";
          identityFile = "~/.ssh/tangled";
        };
      };
    };
}
