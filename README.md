# omni

One Nix flake for three hosts. Lix, flake-parts and import-tree. Home Manager
owns as much as possible. Configuration goes to XDG paths.

| Host | System | Use |
| --- | --- | --- |
| `anti` | macOS, nix-darwin | daily machine |
| `devil` | NixOS in a Kata VM on [infra](https://github.com/bfeitknecht/infra) | development, agents |
| `vm` | NixOS in microvm.nix | test bed |

## How it fits together

```mermaid
flowchart LR
  subgraph features[features/]
    f[one file per feature]
  end
  f --> hm[homeManager.default]
  f --> dm[darwin.default]
  f --> nm[nixos.default]
  dm --> anti[anti]
  nm --> devil[devil]
  nm --> vm[vm]
  hm --> anti
  hm --> devil
  hm --> vm
  anti & devil & vm --> homes[homes.nix: standalone homes]
  sops[(secrets, sops)] --> anti & devil
  devil -->|rootfs tarball| ghcr[(GHCR image)] --> kata[Kata pod]
```

Every `.nix` file in `modules/` is a flake-parts module. The path has no
meaning for Nix. A feature sets `flake.modules.<class>.<name>` for each class
that it touches, in one file.

## Use

```sh
nh darwin switch        # on anti
nh os switch .#devil    # in devil
nh home switch          # Home Manager only
nix run .#vm            # test VM, on a Linux host
```

## Install on a new Mac

```sh
curl -fsSL https://raw.githubusercontent.com/bfeitknecht/omni/master/install.sh | sh -s -- anti
```

The script asks for the age key and runs the first switch. You can run it again
safely. `--dry-run` prints the commands only. The manual steps are in
[docs/bootstrap.md](docs/bootstrap.md).

## Layout

```text
flake.nix            inputs and import-tree
modules/flake/       systems, dev shell, Lix overlay, standalone homes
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
- [docs/starship.md](docs/starship.md): prompt specification
- [secrets/README.md](secrets/README.md): age keys
- [ROADMAP.md](ROADMAP.md): open work
