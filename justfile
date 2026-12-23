# List commands.
default:
    @just --list

# Format sources. Use --check to report differences.
fmt *flags:
    @treefmt {{ if flags == "--check" { "--ci" } else { flags } }}

# Check bootstrap and worker scripts.
lint:
    shellcheck install.sh modules/packages/agent/*.sh
    ruff check --no-cache modules/packages/agent
    ty check --python-platform linux modules/packages/agent

# Evaluate hosts and test the proxy. On devil, --agent boots VMs; --online adds network tests.
[arg("agent", long, value="yes")]
[arg("online", long, value="yes")]
test agent="no" online="no":
    @case "{{ agent }}:{{ online }}" in \
      no:no) uv run --offline --no-project --no-cache "$(command -v python3)" -B -m unittest discover -s modules/packages/agent && nix flake check --no-build --no-write-lock-file ;; \
      yes:no) bash modules/packages/agent/test.sh ;; \
      yes:yes) bash modules/packages/agent/test.sh --online ;; \
      *) echo 'Use --online with --agent on devil' >&2; exit 2 ;; \
    esac

# Run the portable checks. The worker tests need KVM on devil.
check: (fmt "--check") lint test
