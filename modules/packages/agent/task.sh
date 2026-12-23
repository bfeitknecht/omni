#!/usr/bin/env bash
set -euo pipefail
export PATH=/run/current-system/sw/bin

mapfile -d '' -t args <argv
mkdir repo
cd repo
if [[ -f ../source.tar ]]; then tar -xf ../source.tar; fi
if ((${#args[@]})); then exec -- "${args[@]}"; fi

[[ $(id -un) == worker ]]
interfaces=(/sys/class/net/*)
[[ ${interfaces[*]} == /sys/class/net/lo ]]
[[ -z ${SSH_AUTH_SOCK:-}${KUBECONFIG:-}${AGENT_CANARY:-} ]]
for path in /home/ai /home/bf /run/secrets /dev/kvm /run/podman/podman.sock /nix/var/nix/daemon-socket/socket /tmp/previous; do
  [[ ! -e $path ]] || {
    echo "Unexpected guest path: $path" >&2; exit 1
  }
done
touch /tmp/previous
echo "agent: offline worker ready"
