# omni

One Nix flake for three hosts. Lix, flake-parts and import-tree. Home Manager
owns as much as possible. Configuration goes to XDG paths.

| Host    | System                            | Use                 |
| ------- | --------------------------------- | ------------------- |
| `anti`  | macOS, nix-darwin                 | daily machine       |
| `devil` | NixOS VM on VSOS (Proxmox at ETH) | development, agents |
| `vm`    | NixOS in microvm.nix              | test bed            |

## How it fits together

```mermaid
flowchart LR
  subgraph features[features/]
    f[one file per feature]
  end
  f --> defaults["default: homeManager, darwin, nixos"]
  f --> named["named: homebrew, apple, ..."]
  hosts[hosts/] -->|import| named
  defaults & hosts --> build[flake/hosts.nix]
  build --> anti & devil & vm
  build --> homes[standalone homes]
  sops[(secrets, sops)] --> anti & devil
```

Every `.nix` file in `modules/` is a flake-parts module. The path has no
meaning for Nix. A feature sets `flake.modules.<class>.<name>` for each class
that it touches, in one file. `default` goes to every host of the class. A host
imports a named feature in its file. `nh home switch` and the system switch
build the same home.

## Use

Run `just check` in the development shell to check the flake without
activation. On devil, `nix run .#agent` starts a disposable offline worker.
Run `just test --agent` to test isolation, exit codes and cancellation.
Use `--online` for normal HTTPS tools with the developer allowlist:

```nu
nix run .#agent -- --policy | from json
nix run .#agent -- --online curl -I https://kubernetes.io/
nix run .#agent -- --online git ls-remote https://github.com/octocat/Hello-World.git HEAD
```

See [worker access and limits](docs/software-factory.md#online-mode).

```sh
nh darwin switch        # on anti
nh os switch .#devil    # in devil
nh home switch          # Home Manager only
nix run .#vm            # test VM, on a Linux host
```

## Install on a new Mac

```sh
curl -fsSL https://tangled.org/0xbf.ch/omni/raw/main/install.sh | sh -s -- anti
```

The script asks for the age key and runs the first switch. You can run it again
safely. `--dry-run` prints the commands only. The manual steps are in
[docs/bootstrap.md](docs/bootstrap.md).

## Layout

```text
flake.nix            inputs and import-tree
modules/flake/       systems, hosts, user, dev shell, Lix overlay
modules/system/      what every host of a class gets
modules/features/    one file per feature
modules/packages/    packages: nix build .#<name>
modules/hosts/       one file per host
secrets/             sops files
certs/               internal CA
install.sh           first install on macOS
```

## Documentation

- [docs/bootstrap.md](docs/bootstrap.md): first install of anti, vm and devil
- [docs/anti.md](docs/anti.md): window keys, apps, paths that stay in the home directory
- [docs/ai.md](docs/ai.md): the agent account on devil
- [docs/software-factory.md](docs/software-factory.md): isolated workers and the supervised pilot
- [docs/pots.md](docs/pots.md): the agent hub with a task inbox (design)
- [docs/starship.md](docs/starship.md): prompt specification
- [secrets/README.md](secrets/README.md): age keys
- [ROADMAP.md](ROADMAP.md): open work
