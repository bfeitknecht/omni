# List commands.
default:
    @just --list

# Format sources. Use --check to report differences.
fmt *flags:
    @treefmt {{ if flags == "--check" { "--ci" } else { flags } }}

# Check the bootstrap script.
lint:
    shellcheck install.sh

# Evaluate hosts. On devil, use --agent to test the worker instead.
[arg("agent", long, value="yes")]
test agent="no":
    @{{ if agent == "yes" { "just _agent" } else { "nix flake check --no-build --no-write-lock-file" } }}

# Run the portable checks. The worker tests need KVM on devil.
check: (fmt "--check") lint test

# Test clean boots, failure, invalid input and cancellation.
_agent:
    #!/usr/bin/env bash
    set -euo pipefail
    worker=$(nix build --no-link --print-out-paths .#agent)/bin/agent
    AGENT_CANARY=host-only "$worker"
    "$worker"
    result=0
    "$worker" bash -c 'exit 37' || result=$?
    [[ $result == 37 ]] || { echo "Expected 37, got $result" >&2; exit 1; }
    bad=$(mktemp /tmp/bad-archive.XXXXXXXX)
    trap 'rm -f "$bad"' EXIT
    echo "not a tar file" >"$bad"
    if "$worker" --archive "$bad" true; then
      echo "Invalid archive accepted" >&2
      exit 1
    fi
    result=0
    timeout -k 10 3 "$worker" sleep 60 || result=$?
    [[ $result == 124 ]] || { echo "Cancellation failed: $result" >&2; exit 1; }
    echo "Two clean boots, exit 37, invalid archive and cancellation passed."
