{ inputs, config, ... }:
let
  inherit (config) username;
  defaultSopsFile = ../../secrets/secrets.sops.yaml;
in
{
  # system secrets, for the hosts that hold the age key
  flake.modules.nixos.secrets = { config, ... }: {
    imports = [ inputs.sops-nix.nixosModules.sops ];

    sops = {
      inherit defaultSopsFile;
      age.keyFile = "${config.users.users.${username}.home}/.config/sops/age/keys.txt";
    };
  };

  flake.modules.homeManager.default =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      imports = [ inputs.sops-nix.homeManagerModules.sops ];

      # each account has its own age key and its own sops file (user below,
      # ai in agent.nix)
      sops.age.keyFile = "${config.xdg.configHome}/sops/age/keys.txt";

      # interactive sops runs (edit/decrypt) find the key without flags
      home.sessionVariables.SOPS_AGE_KEY_FILE = "${config.xdg.configHome}/sops/age/keys.txt";

      # sops-nix's own entry has no order; it must run after the launchd agent/systemd
      # unit exists, else bootstrap fails on a first switch. Order only, script stays sops-nix's.
      home.activation.sops-nix = {
        data = lib.mkOverride 1500 "";
        after = [
          "setupLaunchAgents"
          "reloadSystemd"
        ];
        before = [ ];
      };

      # On darwin the launchd agent writes the secrets seconds after activation; on linux
      # the systemd user service may not exist at boot yet. Readers of a secret go after
      # this entry and call waitForSecret (waits on darwin only, fails if still missing).
      home.activation.sopsSecretsWait = lib.hm.dag.entryAfter [ "sops-nix" ] ''
        waitForSecret() {
          local tries=${if pkgs.stdenv.hostPlatform.isDarwin then "60" else "0"}
          [ -s ${lib.escapeShellArg config.sops.age.keyFile} ] || tries=0
          while [ ! -e "$1" ] && [ "$tries" -gt 0 ]; do
            sleep 1
            tries=$((tries - 1))
          done
          [ -e "$1" ]
        }
      '';
    };

  flake.modules.homeManager.user.sops = { inherit defaultSopsFile; };
}
