# Open work

## Hosts

- [ ] Back up `/home` on [devil](docs/devil.md) with restic and Garage.
      Test a restore.
- [ ] Test NixOS changes in the [VM](docs/bootstrap.md#vm-the-microvm-test-bed).
      Compare the shell and editor with devil.
- [ ] On [anti](docs/anti.md), check the keyboard layout, Hammerspoon, window
      animations, dark mode, Liquid Glass, Dock size, hot corners and App Store apps.
- [ ] Collect project tasks in `ai@devil:~/Projects/todo`. Review inactive
      GitHub repositories with bf before archiving them.

## Models and agents

- [ ] Move [OpenCode](modules/features/opencode.nix) and [aichat](modules/features/aichat.nix)
      to `https://litellm.internal` with the `clients` key. Keep Claude on plan
      login only. Check each route and fallback before use.
- [ ] Test one prompt from each client on anti and devil. Check gateway usage.
      Then retire the old provider keys and finish [rotation](secrets/README.md).
- [ ] Check Raymarch support for the gateway. Compare the ChatGPT and Gemini
      trials before renewal. Review classifier routing later.
- [ ] Revisit [Pots](docs/pots.md) after supervised trials. Start Home Assistant
      access with read permissions only.

## Forges and signing

- [ ] Verify `io@0xbf.ch` and the signing keys on both [forges](docs/ai.md#forges).
      Add the address to GPG. Publish the public keys and `allowed_signers` in apex.
- [ ] Test separate SSH signing keys for Tangled. Keep Ed25519 for GitHub
      and SOS until they support the new keys. Check sshpiper before changing sshmux.
- [ ] Configure jj for bf. Select the identity and signing key by repository.
      Keep GPG for impli and mail. Agents use Git and sign release tags with `git tag -s`.
- [ ] Verify PR creation, CI status and merge with [tg](modules/features/git.nix)
      and the personal PDS.
- [ ] Keep SHA-1 until Lix can load a **clean** SHA-256 flake.
      A dirty checkout can hide [the error](https://github.com/NixOS/nix/issues/9980).
