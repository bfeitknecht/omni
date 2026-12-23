# List commands.
default:
    @just --list

# Format sources. Use --check to report differences.
fmt *flags:
    @treefmt {{ if flags == "--check" { "--ci" } else { flags } }}

# Check the bootstrap script.
lint:
    shellcheck install.sh

# Evaluate hosts. On devil: --agent checks isolation; --infra tests ../infra HEAD in the guest.
[arg("agent", long, value="yes")]
[arg("infra", long, value="yes")]
test agent="no" infra="no":
    @case "{{ agent }}:{{ infra }}" in \
        no:no) nix flake check --no-build --no-write-lock-file ;; \
        yes:no) just _agent ;; \
        no:yes) just _infra ;; \
        *) echo "Choose either --agent or --infra" >&2; exit 2 ;; \
    esac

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

# Test committed infra sources in a disposable KVM worker on devil.
_infra:
    #!/usr/bin/env bash
    set -euo pipefail
    work=$(mktemp -d /tmp/infra-test.XXXXXXXX)
    trap 'rm -f "$work"/{source.tar,output}; rmdir "$work"' EXIT
    rev=$(git -C ../infra rev-parse HEAD)
    worker=$(nix build --no-link --print-out-paths .#agent)/bin/agent
    git -C ../infra archive --format=tar "$rev" kubernetes justfile scripts/artifact.sh tests >"$work/source.tar"
    status=0
    SECONDS=0
    "$worker" --archive "$work/source.tar" just test >"$work/output" || status=$?
    # The guest supplies text only. The host records identity, duration and exit status.
    jq -Rs --arg revision "$rev" --arg worker "$worker" --argjson seconds "$SECONDS" \
      --argjson status "$status" \
      '{task: "infra: just test", $revision, $worker, $seconds, $status, output: .}' "$work/output"
    exit "$status"
