{ inputs, ... }: {
  flake.modules.homeManager.secrets =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      imports = [ inputs.sops-nix.homeManagerModules.sops ];

      sops.age.keyFile = "${config.home.homeDirectory}/.config/sops/age/keys.txt";

      sops.defaultSopsFile = ../../secrets/secrets.sops.yaml;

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
}
