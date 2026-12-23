# omni

This flake declares anti, devil and a test VM. The knot is `origin`.
Never push to the GitHub mirror. Only the owner activates a host or home.

- `modules/hosts/` selects features. `modules/features/` defines them.
  `modules/flake/hosts.nix` assembles systems and homes. Each Nix file under
  `modules/` is a flake-parts module. Stage new modules before evaluation.
- Put project tools in project flakes. Keep the global shell small.
- Read the relevant host note under `docs/`. For the `ai` account read
  `docs/ai.md`. For the planned `pots` account read `docs/pots.md`.
- Never read keys, tokens or decrypted secrets. Keep user credentials,
  OpenCode services and Rex sockets separate.
- Run `just fmt` and `just check`. Report untested platforms. Do not run a switch.
