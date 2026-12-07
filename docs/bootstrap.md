# Bootstrap

### macbook (`anti`)

On a fresh Mac, in Terminal.app (the setup assistant done, FileVault on):

```sh
curl -fsSL https://raw.githubusercontent.com/bfeitknecht/omni/master/install.sh | sh -s -- anti
```

`install.sh` checks the machine (macOS, Apple silicon, not root, a known
host, network, FileVault), lists the manual steps, then sets the Mac's names,
installs the Xcode Command Line Tools, Lix (its own installer, with its own
output), asks for the age key (hidden input) if `~/.config/sops/age/keys.txt`
is missing, clones omni to `~/Projects/omni`, trusts the internal CA
(`certs/internal-ca.crt`, System keychain) and runs the first switch with the
nix-darwin that `flake.lock` pins. Each step is skipped when it is done, so a
re-run is safe. `--dry-run` prints the commands without running them.

From then on, from anywhere: `nh darwin switch`.

After the first switch, by hand:

1. Open Ghostty; log out and in once (Finder and trackpad apply then).
2. Tailscale (the open-source tailscaled, no app):
   `sudo tailscale up --ssh --accept-routes --hostname=anti`, open the link,
   log in as yourself (no tag: the Rex login server on devil needs the
   Tailscale identity), disable key expiry for anti in the admin console.
   Check `ssh devil hostname` and `rex -S devil ls`.
3. Clone the repos to `~/Projects/<repo>` (`git@github.com:bfeitknecht/<repo>.git`).
4. infra: `cd talos; topf talosconfig` and `topf kubeconfig | save -f ../kubeconfig`.
5. Check the internal CA: `security verify-cert -c ~/Projects/omni/certs/internal-ca.crt`.
6. atuin logs in from sops at the switch: check `atuin status`.
7. CLI logins: `gh`, `tea` (devil also `glab`). Rex app: add `ssh://bf@devil`.
8. Claude plan, once on anti (as bf) and once on devil (as ai): `claude auth login`,
   then `opencode auth login claude-agent`. The other models need no login: sops has the keys.

New machine with a new age key instead of the shared one: `secrets/README.md`.

### vm — the microvm test bed (on a NixOS host, e.g. the orbstack nixos vm)

```nu
git clone https://github.com/bfeitknecht/omni.git ~/Projects/omni
cd ~/Projects/omni
nix run .#vm                    # console autologin; TCG when /dev/kvm is missing
```

The guest shares the host /nix/store read-only with a writable tmpfs overlay,
so inside the vm: clone omni, `nh os switch .#vm`. Iterate on the host,
`nix run .#vm` again. QMP control socket: `/var/tmp/omni-vm.qmp`.

### devil — the kata pod image

```nu
# bootstrap only; day-to-day updates are `nh os switch` from inside the pod.
# x86_64-linux (amd64, rzbl) since 2026-11-23; the arm64 line for the Pi is
# gone. Any linux/amd64 nix builder works; from the Mac, an OrbStack
# `nixos/nix` container builds it (everything else substitutes).
nix build .#devil
cp -L result/tarball/nixos-system-x86_64-linux.tar.xz .private/devil.tar.xz   # result points into the build host's nix store — dereference it
docker import --platform linux/amd64 .private/devil.tar.xz ghcr.io/bfeitknecht/devil:latest   # run where the docker daemon lives (OrbStack: on the mac)
# Stop signal: systemd (PID 1) halts on SIGRTMIN+3 and ignores SIGTERM. Without
# it a pod stop hangs (the preStop exec cannot enter the Kata guest). `docker
# import --change` does not take STOPSIGNAL, so one build step adds it.
"FROM ghcr.io/bfeitknecht/devil:latest\nSTOPSIGNAL SIGRTMIN+3\n" | docker build --platform linux/amd64 -t ghcr.io/bfeitknecht/devil:latest -
docker push ghcr.io/bfeitknecht/devil:latest
```

The image is only the bootstrap (the entrypoint lives in the infra tree's
`applications/devil/deployment.yaml` as `command: ["/init"]`). Inside the
booted pod: clone omni, `nh os switch .#devil` — day-to-day
updates never touch the image. Access is tailnet only, no sshd (since
2026-11-24): **ssh** is Tailscale SSH on devil's own node `devil` (`ssh bf@devil`,
no key: the tailnet policy admits bf's own Macs and phones; Zed remote and ish
use it too) and **Rex** (sessions on the VM's personal Rex server, over the same
Tailscale SSH: `ssh://devil`; no Rex tailnet node since 2026-11-27). anti runs
Tailscale SSH too (`ssh anti`, `ssh://anti`; the open-source tailscaled).
Break-glass: `kubectl exec` into the pod. No browser terminal: the
ghostty-web page was removed 2026-11-20.
