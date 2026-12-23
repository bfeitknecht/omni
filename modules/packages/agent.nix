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
                ];
                unitConfig = {
                  SuccessAction = "poweroff";
                  FailureAction = "poweroff";
                };
                serviceConfig = {
                  Type = "oneshot";
                  TimeoutStartSec = "5min";
                };
                script = ''
                  set -euo pipefail
                  cd /home/worker
                  # Only the host creates this outer archive. Extract project data as worker.
                  tar -xf /dev/vdb
                  chmod a+r task.sh
                  if [[ -f source.tar ]]; then chmod a+r source.tar; fi
                  status=0
                  runuser -u worker -- ${pkgs.bash}/bin/bash task.sh > /run/result 2>&1 || status=$?
                  if (( $(stat -c %s /run/result) > 4000000 )); then
                    echo "agent: output exceeded 4 MB" > /run/result
                    status=1
                  fi
                  {
                    echo "agent $status"
                    cat /run/result
                  } | dd of=/dev/vdc conv=fsync status=none
                '';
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
          ];
          text = ''
            if [[ ''${1:-} == --help ]]; then
              echo "Usage: agent [--archive project.tar] [command [args...]]"
              echo "Run one command offline. Without a command, check the guest boundary."
              exit 0
            fi
            [[ -r /dev/kvm && -w /dev/kvm ]] || { echo "agent: KVM required" >&2; exit 1; }
            work=$(mktemp -d /tmp/agent.XXXXXXXX)
            job=
            # The EXIT trap calls this on success, failure and cancellation.
            # shellcheck disable=SC2329
            cleanup() {
              if [[ -n $job ]]; then
                kill -TERM "$job" 2>/dev/null || true
                wait "$job" || true
              fi
              rm -f "$work"/{task.sh,source.tar,task.tar,result.raw}
              rmdir "$work"
            }
            trap 'cleanup' EXIT
            trap 'exit 130' INT
            trap 'exit 143' TERM HUP
            files=(task.sh)
            if [[ ''${1:-} == --archive ]]; then
              [[ $# -ge 2 && -f $2 ]] || { echo "agent: expected a tar file" >&2; exit 1; }
              [[ $(stat -Lc %s -- "$2") -le 134217728 ]] || { echo "agent: archive exceeds 128 MiB" >&2; exit 1; }
              cp -- "$2" "$work/source.tar"
              files+=(source.tar)
              shift 2
            fi
            cd "$work"
            if (( $# == 0 )); then
              # Expand the checks inside the guest.
              # shellcheck disable=SC2016
              set -- bash -ec 'test "$(id -un)" = worker
                test "$(ls /sys/class/net)" = lo
                test ! -e /home/ai
                test ! -e /home/bf
                test ! -e /run/secrets
                test ! -e /dev/kvm
                test ! -e /run/podman/podman.sock
                test -z "''${SSH_AUTH_SOCK:-}''${KUBECONFIG:-}''${AGENT_CANARY:-}"
                test ! -S /nix/var/nix/daemon-socket/socket
                test ! -e /tmp/previous
                touch /tmp/previous
                echo "agent: offline worker ready"'
            fi
            {
              echo 'set -euo pipefail
                export PATH=/run/current-system/sw/bin
                mkdir repo
                cd repo
                if [[ -f ../source.tar ]]; then tar -xf ../source.tar; fi'
              printf 'exec '
              printf '%q ' "$@"
              echo
            } > task.sh
            tar -cf task.tar "''${files[@]}"
            truncate -s 4M result.raw
            # Bash can interrupt wait to forward cancellation to the VM.
            timeout -k 5 330 env -i PATH="$PATH" ${runner}/bin/microvm-run </dev/null &
            job=$!
            wait "$job"
            job=
            IFS= read -r -n 16 header <result.raw || true
            [[ $header =~ ^agent\ ([0-9]{1,3})$ ]] || { echo "agent: no result" >&2; exit 1; }
            status=$((10#''${BASH_REMATCH[1]}))
            (( status <= 255 )) || exit 1
            LC_ALL=C tr -cd '\11\12\40-\176' <result.raw | sed '1d'
            exit "$status"
          '';
        };
      }
    );
}
