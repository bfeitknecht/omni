# List commands.
default:
    @just --list

# Format sources. Use --check to report differences.
fmt *flags:
    @treefmt {{ if flags == "--check" { "--ci" } else { flags } }}

# Check bootstrap and worker scripts.
lint:
    shellcheck install.sh modules/packages/agent/*.sh

# Evaluate hosts. On devil, use --agent to test the worker instead.
[arg("agent", long, value="yes")]
test agent="no":
    @{{ if agent == "yes" { "bash modules/packages/agent/test.sh" } else { "nix flake check --no-build --no-write-lock-file" } }}

# Run the portable checks. The worker tests need KVM on devil.
check: (fmt "--check") lint test
