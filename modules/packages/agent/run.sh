#!/usr/bin/env bash
set -euo pipefail

if [[ ${1:-} == --help ]]; then
  echo "Usage: agent [--online] [--archive project.tar] [command [args...]]"
  echo "Offline by default. --online allows HTTPS according to the developer policy."
  echo "Use --policy to print the domains and credential bindings."
  exit 0
fi
if [[ ${1:-} == --policy ]]; then
  # shellcheck disable=SC2154 # Nix pins the policy outside the guest.
  cat "$policy"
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
  rm -f "$work"/{argv,source.tar,task.tar,result.raw,fetch,fetch_8080,cert.pem,tls.key,bindings}
  rmdir "$work"
}
trap 'cleanup' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP

vm=()
files=(argv)
if [[ ${1:-} == --online ]]; then
  shift
  (($#)) || {
    echo "agent: --online requires a command" >&2; exit 2
  }
  # Only the public certificate enters the VM. Issue a fresh one per run.
  # shellcheck disable=SC2154
  openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 1 \
    -subj /CN=agent -addext "subjectAltName=$sans" -addext "basicConstraints=critical,CA:FALSE" \
    -keyout "$work/tls.key" -out "$work/cert.pem" -quiet
  jq -r '.services[].env' "$policy" >"$work/bindings"
  while read -r var; do
    [[ $var =~ ^[A-Z][A-Z0-9_]+_API_KEY$ ]] || {
      echo "agent: invalid binding" >&2; exit 2
    }
    binding=AGENT_$var
    [[ ${!binding:-} =~ ^[[:graph:]]+$ ]] || {
      echo "agent: missing or invalid $binding" >&2; exit 2
    }
  done <"$work/bindings"
  files+=(cert.pem bindings)
  vm=(--vsock "cid=3,socket=fetch")
  # Only explicitly bound host credentials go to the proxy. Never put them in argv.
  # shellcheck disable=SC2154
  env -i "${proxy[@]}" "$work" < <(
    while read -r var; do
      binding=AGENT_$var
      printf '%s\n' "${!binding}"
    done <"$work/bindings"
  ) &
  broker=$!
fi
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
