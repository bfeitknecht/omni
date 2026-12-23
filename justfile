# List commands.
default:
    @just --list

# Format sources. Use --check to report differences.
fmt *flags:
    @treefmt {{ if flags == "--check" { "--ci" } else { flags } }}

# Check the bootstrap script.
lint:
    shellcheck install.sh

# Evaluate the flake without activating a host.
test:
    nix flake check --no-build --no-write-lock-file

# Run all local checks.
check: (fmt "--check") lint test
