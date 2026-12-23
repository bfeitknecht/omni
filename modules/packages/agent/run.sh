#!/usr/bin/env bash
set -euo pipefail

if [[ ${1:-} == --help ]]; then
  echo "Usage: agent [--allow host] [--archive project.tar] [command [args...]]"
  echo "Offline by default. --allow enables agent-get for one public HTTPS host."
  exit 0
fi
[[ -r /dev/kvm && -w /dev/kvm ]] || {
  echo "agent: KVM required" >&2; exit 1
}

work=$(mktemp -d /tmp/agent.XXXXXXXX)
job=
broker=
# shellcheck disable=SC2329 # Called by the EXIT trap.
cleanup() {
  if [[ -n $job ]]; then
    kill -TERM "$job" 2>/dev/null || true
    wait "$job" || true
  fi
  if [[ -n $broker ]]; then
    kill "$broker" 2>/dev/null || true
    wait "$broker" || true
  fi
  rm -f "$work"/{argv,source.tar,task.tar,result.raw,fetch,fetch_8080}
  rmdir "$work"
}
trap 'cleanup' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP

vm=()
if [[ ${1:-} == --allow ]]; then
  [[ $# -ge 3 && ${#2} -le 253 && $2 =~ ^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$ ]] || {
    echo "agent: expected --allow hostname and a command" >&2; exit 2
  }
  # Cloud Hypervisor maps CID 2, port 8080 to fetch_8080 in this task's directory.
  vm=(--vsock "cid=3,socket=fetch")
  # shellcheck disable=SC2154
  env -i "${proxy[@]}" "$work/fetch_8080" "$2" &
  broker=$!
  shift 2
fi

files=(argv)
if [[ ${1:-} == --archive ]]; then
  [[ $# -ge 2 && -f $2 ]] || {
    echo "agent: expected a tar file" >&2; exit 1
  }
  # Limit the copy even if the file grows after the size check.
  limit=$((128 * 1024 * 1024))
  [[ $(stat -Lc %s -- "$2") -le $limit ]] || {
    echo "agent: archive exceeds 128 MiB" >&2; exit 1
  }
  head -c "$((limit + 1))" -- "$2" >"$work/source.tar"
  [[ $(stat -c %s "$work/source.tar") -le $limit ]] || {
    echo "agent: archive grew during copy" >&2; exit 1
  }
  files+=(source.tar)
  shift 2
fi

cd "$work"
# Transport arguments as data. An empty file selects the self-test.
: >argv
if (($#)); then printf '%s\0' "$@" >argv; fi
tar -cf task.tar "${files[@]}"
truncate -s 4M result.raw

# Bash can interrupt wait to forward cancellation to the VM.
timeout -k 5 330 env -i PATH="$PATH" microvm-run "${vm[@]}" </dev/null &
job=$!
wait "$job"
job=

IFS= read -r -n 16 header <result.raw || true
[[ $header =~ ^agent\ ([0-9]{1,3})$ ]] || {
  echo "agent: no result" >&2; exit 1
}
status=$((10#${BASH_REMATCH[1]}))
((status <= 255)) || exit 1
LC_ALL=C tr -cd '\11\12\40-\176' <result.raw | sed '1d'
exit "$status"
