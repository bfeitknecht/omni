#!/usr/bin/env bash
set -euo pipefail

worker=$(nix build --no-link --print-out-paths .#agent)/bin/agent
fixture=$(mktemp /tmp/agent-test.XXXXXXXX)
trap 'rm -f "$fixture"' EXIT

expect_exit() {
  local expected=$1 actual=0
  shift
  "$@" || actual=$?
  [[ $actual == "$expected" ]] || {
    echo "Expected exit $expected, got $actual" >&2; exit 1
  }
}

AGENT_CANARY=host-only "$worker"
if [[ ${1:-} == --online ]]; then
  # shellcheck disable=SC2016 # Inspect the guest's interfaces.
  "$worker" --allow kubernetes.io bash -ec '
    [[ $(ls /sys/class/net) == lo ]]
    if agent-get https://example.org/; then exit 1; fi
    agent-get https://kubernetes.io/ > page
    grep -qi kubernetes page
  '
  expect_exit 1 "$worker" agent-get https://kubernetes.io/
  expect_exit 124 timeout -k 10 3 "$worker" --allow kubernetes.io sleep 60
  echo "Approved download, denied host, offline reset and proxy cancellation passed."
fi
"$worker"
expect_exit 37 "$worker" bash -c 'exit 37'
[[ $("$worker" printf '<%s>' 'a b' '' '*' "\$HOME") == "<a b><><*><\$HOME>" ]]

echo "not a tar file" >"$fixture"
expect_exit 2 "$worker" --archive "$fixture" true
truncate -s 134217729 "$fixture"
expect_exit 1 "$worker" --archive "$fixture" true
expect_exit 1 "$worker" head -c 4000001 /dev/zero
expect_exit 124 timeout -k 10 3 "$worker" sleep 60
echo "Worker passed: clean boots, arguments, exit status, input and output limits, cancellation."
