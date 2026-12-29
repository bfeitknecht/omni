# The commands for this repository.

# List the commands
default:
    @just --list

# Format every file (treefmt.toml). --check only reports.
[arg("check", long, value="--ci")]
fmt check="":
    treefmt {{ check }}

# Preview bootstrap and evaluate all platforms without activation.
test:
    sh install.sh anti --dry-run >/dev/null
    nix flake check --all-systems --no-build --no-write-lock-file
    nix eval --no-write-lock-file --raw .#darwinConfigurations.anti.system.drvPath >/dev/null

# Everything CI runs: format, lint, tests
check: (fmt "--ci") _lint test

# Check shell scripts and unused Nix bindings.
_lint:
    shellcheck install.sh
    deadnix --fail flake.nix modules
