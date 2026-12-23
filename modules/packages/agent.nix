{ inputs, ... }:
{
  perSystem =
    {
      pkgs,
      lib,
      system,
      ...
    }:
    lib.optionalAttrs (system == "x86_64-linux") (
      let
        policy = builtins.fromJSON (builtins.readFile ./agent/policy.json);
        domains = lib.unique (
          policy.docs ++ policy.github ++ policy.registries ++ builtins.attrNames policy.services
        );
        # A separate system keeps host users, Home Manager and sops out of the guest.
        guest = inputs.nixpkgs.lib.nixosSystem {
          modules = [
            inputs.microvm.nixosModules.microvm
            ({ modulesPath, pkgs, ... }: {
              imports = [ (modulesPath + "/profiles/minimal.nix") ];
              nixpkgs.hostPlatform = system;
              system.stateVersion = "26.05";
              networking.hostName = "agent";
              networking.useDHCP = false;
              # Only online runs start the local TLS relay. No upstream DNS in the VM.
              networking.hosts."127.0.0.1" = domains;
              system.nssDatabases.hosts = lib.mkForce [ "files" ];
              nix.enable = false;
              security.sudo.enable = false;
              users.users.worker.isNormalUser = true;
              microvm = {
                hypervisor = "cloud-hypervisor";
                socket = null;
                vcpu = 2;
                mem = 2560;
                interfaces = [ ];
                shares = [ ];
                cloud-hypervisor.extraArgs = [
                  "--serial"
                  "null"
                ];
                # vda is the guest closure. Never mount guest filesystems on the host.
                volumes =
                  map
                    (image: {
                      inherit image;
                      mountPoint = null;
                      autoCreate = false;
                      readOnly = image == "task.tar";
                    })
                    [
                      "task.tar"
                      "result.raw"
                    ];
              };
              environment.systemPackages = with pkgs; [
                curl
                bun
                gitMinimal
                just
                kubectl
                fluxcd
                jq
                yq-go
                ripgrep
                shellcheck
              ];
              systemd.services.task = {
                wantedBy = [ "multi-user.target" ];
                requires = [
                  "dev-vdb.device"
                  "dev-vdc.device"
                ];
                after = [
                  "dev-vdb.device"
                  "dev-vdc.device"
                  "systemd-user-sessions.service"
                ];
                path = with pkgs; [
                  util-linux
                  gnutar
                  bash
                  socat
                ];
                unitConfig = {
                  SuccessAction = "poweroff";
                  FailureAction = "poweroff";
                };
                serviceConfig = {
                  Type = "oneshot";
                  TimeoutStartSec = "5min";
                };
                environment.TASK = "${./agent/task.sh}";
                script = builtins.readFile ./agent/guest.sh;
              };
            })
          ];
        };
        runner = guest.config.microvm.declaredRunner;
      in
      {
        packages.agent = pkgs.writeShellApplication {
          name = "agent";
          runtimeInputs = with pkgs; [
            coreutils
            gnutar
            gnused
            openssl
            jq
            runner
          ];
          inheritPath = false;
          text = ''
            policy=${./agent/policy.json}
            sans=${lib.escapeShellArg (lib.concatMapStringsSep "," (host: "DNS:${host}") domains)}
            proxy=( ${
              pkgs.python3.withPackages (p: [ p.aiohttp ])
            }/bin/python3 -s ${./agent/proxy.py} ${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt "$policy" )
          ''
          + builtins.readFile ./agent/run.sh;
        };
      }
    );
}
