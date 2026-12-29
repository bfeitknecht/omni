# The commands for this repository.

# List the recipes
default:
    @just --list

# Format every file (treefmt.toml). `just fmt --check` only reports.
fmt *flags:
    treefmt {{ if flags == "--check" { "--ci" } else { flags } }}

# Check shell scripts and unused Nix bindings.
lint:
    shellcheck install.sh
    deadnix --fail flake.nix modules

# Preview bootstrap and evaluate all platforms without activation.
test:
    sh install.sh anti --dry-run >/dev/null
    nix flake check --all-systems --no-build --no-write-lock-file
    nix eval --no-write-lock-file --raw .#darwinConfigurations.anti.system.drvPath >/dev/null

# Everything: format check, lint, tests
check: (fmt "--check") lint test
