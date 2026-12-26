# secrets

Encrypted per-user secrets (ssh keys, the gpg identity, tokens), consumed by
home-manager via sops-nix. Everything here is encrypted at rest with age;
encrypted files carry the `.sops.` pre-extension. Policy: one ssh key per
service. Prefer hybrid `mldsa44-ed25519`. Use ECDSA P-384 when the server
cannot use hybrid keys. If neither works, keep the existing key and record
the blocker in the [roadmap](../ROADMAP.md#key-migration). No RSA.

Recipients are post-quantum age keys only (`age1pq1…`, ML-KEM-768 + X25519).
A legacy X25519 recipient (`age1…` without `pq`) makes the file decryptable
by a future quantum computer. Do not add one.

The age key itself can never live inside sops — sops needs it to decrypt.
It lives at `~/.config/sops/age/keys.txt` on each machine; new machines
either generate a fresh key (then add its public half as a recipient below)
or receive the key file out-of-band.

## Bootstrap (once per machine)

```nu
# 1. age identity (age >= 1.4.0 makes a post-quantum key) — never commit the private half
mkdir ~/.config/sops/age
age-keygen -o ~/.config/sops/age/keys.txt

# 2. print the public key (age1pq1…, about 2000 characters), add it to
#    .sops.yaml (creation_rules.age, comma-separated when several machines decrypt)
age-keygen -y ~/.config/sops/age/keys.txt
```

Check a file: every line must say `yes`.

```nu
open secrets/secrets.sops.yaml | get sops.age.enc | each { $in | age-inspect --json | from json | get postquantum }
```

## ai (devil)

The account `ai` has its own age key (`/home/ai/.config/sops/age/keys.txt`)
and its own file, `secrets/ai.sops.yaml`, encrypted to ai's key and to bf's.
The [agent module](../modules/features/agent.nix) uses only this file.
The key for `ai` cannot decrypt `secrets.sops.yaml`.

## Gotchas

- sops-nix **owns** the secret paths after activation (`~/.ssh/github`, …)
  and rewrites them on every switch — back up `~/.ssh` before the first
  secrets switch on a machine that already has keys, and make sure the
  sops file holds the exact current key material.
- nix reads **tracked** files only on a dirty tree: `git add` the sops file
  before switching.
- Rotating / adding recipients: `sops updatekeys secrets/secrets.sops.yaml`,
  then `sops rotate --in-place secrets/secrets.sops.yaml` (new data key).
