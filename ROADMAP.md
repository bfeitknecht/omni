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

## Key migration

Prefer post-quantum signatures and key exchange. Use P-384 as the classical
minimum. See [bootstrap rules](secrets/README.md). Coordinate host pins and
provider changes with `infra/ROADMAP.md` under **PQ rotation**.

- [x] Check the SSH client policy on anti and devil. It requires hybrid
      exchange (ML-KEM or sntrup). This does not cover host or user signatures.
      Use P-384 for the temporary devil install key.
- [ ] Check bf's GitHub, Tangled, SOS and VSOS keys. Test hybrid or P-384
      login per service. Keep the VSOS console available during the change.
      Check GitHub and knot host signatures separately. Both pins in
      `modules/features/ssh.nix` use Ed25519. Verify replacements out of band.
- [ ] Split ai's shared GitHub and knot push key. Check ai's signing key
      separately. Update both profiles and `allowed_signers`. Test a push
      and a signed commit on each forge before revoking old access.
- [ ] Check bf's GPG primary key and signing and encryption subkeys for mail
      and impli. Keep old decryption keys offline. Verify a test message.
- [ ] Check credentials from old SOPS history for both accounts. Confirm
      revocation of old SSH, GitHub, kube and model credentials. Atuin and
      the devil password are done. Keep the age recipients hybrid.
- [ ] Check Tailscale SSH, Serve, Rex and the agent browser connection on
      devil. Record the actual TLS and SSH algorithms. Check FileVault,
      devil storage and backup recovery before copying private data.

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
- [ ] Test separate SSH signing keys for Tangled and GitHub. Check signature
      verification on each forge before switching.
- [ ] Configure jj for bf. Select the identity and signing key by repository.
      Keep GPG for impli and mail. Agents use Git and sign release tags with `git tag -s`.
- [ ] Verify PR creation, CI status and merge with [tg](modules/features/git.nix)
      and the personal PDS.
- [ ] Keep SHA-1 until Lix can load a **clean** SHA-256 flake.
      A dirty checkout can hide [the error](https://github.com/NixOS/nix/issues/9980).
