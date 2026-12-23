# List commands.
default:
    @just --list

# Format sources. Use --check to report differences.
fmt *flags:
    @treefmt {{ if flags == "--check" { "--ci" } else { flags } }}

# Check the bootstrap script.
lint:
    shellcheck install.sh

# Evaluate hosts without building or activating them.
test:
    nix flake check --no-build --no-write-lock-file

# Run the portable checks. The worker tests need KVM on devil.
check: (fmt "--check") lint test

# Test two clean boots and the exit status of a failed command.
test-agent:
    #!/usr/bin/env bash
    set -euo pipefail
    worker=$(nix build --no-link --print-out-paths .#agent)/bin/agent
    AGENT_CANARY=host-only "$worker"
    "$worker"
    result=0
    "$worker" bash -c 'exit 37' || result=$?
    [[ $result == 37 ]] || { echo "Expected 37, got $result" >&2; exit 1; }
    echo "Two clean boots. The guest returned exit code 37."

# Test committed infra sources in a disposable KVM worker on devil.
test-infra:
    #!/usr/bin/env bash
    set -euo pipefail
    archive=$(mktemp /tmp/infra.XXXXXXXX)
    trap 'rm -f "$archive"' EXIT
    rev=$(git -C ../infra rev-parse HEAD)
    echo "Testing infra $rev"
    git -C ../infra archive --format=tar "$rev" kubernetes justfile scripts/artifact.sh tests >"$archive"
    nix run .#agent -- --archive "$archive" just test
