# List commands.
default:
    @just --list

# Format sources. Use --check to report differences.
[positional-arguments]
fmt *flags:
    @if [ "$#" -eq 1 ] && [ "$1" = "--check" ]; then treefmt --ci; else treefmt "$@"; fi

# Check shell scripts and unused Nix bindings.
lint:
    shellcheck install.sh
    deadnix --fail flake.nix modules

# Preview bootstrap and evaluate all platforms without activation.
test:
    sh install.sh anti --dry-run >/dev/null
    nix flake check --all-systems --no-build --no-write-lock-file
    nix eval --no-write-lock-file --raw .#darwinConfigurations.anti.system.drvPath >/dev/null

# Run all local checks.
check: (fmt "--check") lint test
