{
  flake.modules.homeManager.ssh =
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
      sops.secrets = {
        "ssh/github".path = "${config.home.homeDirectory}/.ssh/github";
        "ssh/github.pub".path = "${config.home.homeDirectory}/.ssh/github.pub";
        "ssh/forgejo".path = "${config.home.homeDirectory}/.ssh/forgejo";
        "ssh/forgejo.pub".path = "${config.home.homeDirectory}/.ssh/forgejo.pub";
        "ssh/tangled".path = "${config.home.homeDirectory}/.ssh/tangled";
        "ssh/tangled.pub".path = "${config.home.homeDirectory}/.ssh/tangled.pub";
      };

      # HM's built-in Host * defaults are deprecated; we declare everything
      # we want explicitly below
      programs.ssh.enableDefaultConfig = false;

      programs.ssh = {
        enable = true;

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

        # Tailscale SSH on both machines (no key, no sshd: the tailnet policy
        # decides). Zed remote and Rex (ssh://devil, ssh://anti) use it.
        # `tailscale nc` reaches the node through tailscaled, so no MagicDNS
        # and no tun device are needed (devil has neither).
        settings."devil anti" = {
          user = config.home.username;
          proxyCommand = "${lib.getExe pkgs.tailscale} nc %h %p";
        };

      };
    };
}
