# omni

One flake configures three hosts. Lix runs Nix commands. Home Manager
manages the user accounts. Only the owner activates changes.

| Host  | Platform                  | Guide                                                          |
| ----- | ------------------------- | -------------------------------------------------------------- |
| anti  | Apple silicon, nix-darwin | [Install](docs/bootstrap.md) · [Desktop and XDG](docs/anti.md) |
| devil | x86-64 NixOS on VSOS      | [Recovery](docs/devil.md) · [Agent access](docs/ai.md)         |
| vm    | ARM64 Linux, microvm.nix  | [Run the VM](docs/bootstrap.md#vm-the-microvm-test-bed)        |

## Change a feature

1. Edit the [feature](modules/features/). Keep its system and home settings
   together. See the [Starship specification](docs/starship.md) and
   [prompt configuration](modules/features/starship.nix).
2. Use `default` for all hosts of a class. For an optional feature, import
   it from the [host](modules/hosts/). The [host builder](modules/flake/hosts.nix)
   uses the same modules for embedded and standalone homes.
3. Stage new files. [The flake](flake.nix) loads all tracked Nix modules
   under `modules/`. Run `just fmt` and `just check` in the development shell.
4. Push to `origin` on the knot. [Spindle](.tangled/workflows/mirror.yaml)
   updates the GitHub mirror.

## Use

| Task                            | Command                |
| ------------------------------- | ---------------------- |
| Try the editor                  | `nix run .#nvim`       |
| Update anti                     | `nh darwin switch`     |
| Update devil from this checkout | `nh os switch .#devil` |
| Update only bf's home           | `nh home switch`       |

[Secret management](secrets/README.md) · [Open work](ROADMAP.md)

## License

[MIT](LICENSE).
