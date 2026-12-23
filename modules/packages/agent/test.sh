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
  "$worker" --online bash -euo pipefail -c '
    [[ $(ls /sys/class/net) == lo ]]
    if curl -fsS https://example.org/; then exit 1; fi
    [[ $(curl -sS -o /dev/null -w "%{http_code}" -X POST https://kubernetes.io/) == 403 ]]
    [[ $(curl -sS -o /dev/null -w "%{http_code}" -H "Host: example.org" https://kubernetes.io/) == 403 ]]
    curl -fsS https://kubernetes.io/ > page
    grep -qi kubernetes page
    git clone -q --depth=1 https://github.com/octocat/Hello-World.git checkout
    test -f checkout/README
    curl -fsS https://pypi.org/pypi/pip/json -o pip.json
    curl -fsS https://index.crates.io/config.json -o crates.json
    echo "{}" >package.json
    bun add --ignore-scripts is-number@7.0.0
    test -f node_modules/is-number/package.json
  '
  expect_exit 7 "$worker" curl -fsS https://kubernetes.io/
  expect_exit 124 timeout -k 10 3 "$worker" --online sleep 60
  echo "HTTPS policy, Git clone, registries, offline reset and cancellation passed."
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
