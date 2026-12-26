# Bootstrap

## anti: the MacBook

On a fresh Mac, in Terminal.app (the setup assistant done, FileVault on):

```sh
curl -fsSL https://tangled.org/0xbf.ch/omni/raw/main/install.sh | sh -s -- anti
```

`install.sh` checks the machine (macOS, Apple silicon, not root, a known
host, network, FileVault), lists the manual steps, then sets the Mac's names,
installs the Xcode Command Line Tools, Lix (its own installer, with its own
output), asks for the age key (hidden input) if `~/.config/sops/age/keys.txt`
is missing, clones omni to `~/Projects/omni`, trusts the internal CA
(`certs/internal-ca.crt`, System keychain) and runs the first switch with the
nix-darwin that `flake.lock` pins. Each step is skipped when it is done, so a
re-run is safe. `--dry-run` prints the commands without running them.

Preview with `sh install.sh anti --dry-run`. The preview skips machine
and network checks. For later updates, run `nh darwin switch`.

### After the first switch

1. Open Ghostty; log out and in once (Finder and trackpad apply then).
2. Tailscale (the open-source tailscaled, no app):
   `sudo tailscale up --ssh --accept-routes --hostname=anti`, open the link,
   log in as yourself (no tag: the Rex login server on devil needs the
   Tailscale identity), disable key expiry for anti in the admin console.
   Check `ssh devil hostname` and `rex -S devil ls`.
3. Clone the repos to `~/Projects/<repo>`: `git@github.com:bfeitknecht/<repo>.git`, or
   `git@knot.0xbf.ch:0xbf.ch/<repo>` for cv, omni and personal projects.
4. infra: `cd talos; topf talosconfig` and `topf kubeconfig | save -f ../kubeconfig`.
5. Check the internal CA: `security verify-cert -c ~/Projects/omni/certs/internal-ca.crt`.
6. atuin logs in from sops at the switch: check `atuin status`.
7. Sign in to `gh`. In Rex, select `devil` for personal work or `ai` for agent sessions.
8. Check the [configured providers](../modules/features/opencode.nix).

For a new age identity, see [secret management](../secrets/README.md).

## vm: the microvm test bed

Use an `aarch64-linux` host, for example NixOS in OrbStack on anti.

```nu
git clone https://knot.0xbf.ch/0xbf.ch/omni ~/Projects/omni
cd ~/Projects/omni
nix run .#vm                    # console autologin; TCG when /dev/kvm is missing
```

The guest shares the host /nix/store read-only with a writable tmpfs overlay,
so inside the vm: clone omni, `nh os switch .#vm`. Iterate on the host,
`nix run .#vm` again. QMP control socket: `/var/tmp/omni-vm.qmp`.

## devil: the VSOS VM

Follow the [installation and recovery guide](devil.md).
Check [Rex and SSH access](ai.md#access-from-anti) from anti.
