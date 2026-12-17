# devil on VSOS

devil is a plain NixOS VM on VSOS (SOSETH, Proxmox at ETH), outside the cluster since
2026-12-16. Host config: `modules/hosts/devil-vsos.nix` (flake name `devil`). VM: 4 vCPU,
8 GB RAM, 64 GB SSD (`sda`), 512 MB swap disk (`sdb`), UEFI, static `192.33.91.34/24` and
`2001:67c:10ec:49c3::8b/118`. Serial console: `ssh devil@sshportal.sos.ethz.ch` (key `~/.ssh/vsos` from sops, registered in
vmwiz; `features/ssh.nix` sets it).

Commands are nushell. Steps 1 to 3 are the record of the move off the Kata devil on rzbl
("old devil"). For a reinstall, run step 1 from any x86_64 Nix machine that holds devil's
age key (on the VM: `~/.config/sops/age/keys.txt` of bf), and skip step 3.

## 1. Install NixOS (bf, from the old devil)

nixos-anywhere boots an installer over Debian (kexec), partitions both disks (wipes them),
installs `devil` and reboots. It runs on the old devil: that machine is x86_64 (it builds
the system) and holds devil's sops age key, which the VM needs for the bf password.

1. A one-time SSH key on the old devil, allowed on the VM through anti:
   ```nu
   # old devil (bf)
   ssh-keygen -t ed25519 -N "" -f ~/.ssh/vsos-install -C vsos-install
   cat ~/.ssh/vsos-install.pub
   # anti: paste the line from above in place of KEY
   "KEY" | ssh debian@devil.vsos.ethz.ch 'cat >> ~/.ssh/authorized_keys'
   ```
2. The age key goes along as an extra file, owned by bf (uid 1000):
   ```nu
   # old devil (bf)
   cd ~/Projects/omni; git pull
   let x = (mktemp -d)
   mkdir ($x | path join home/bf/.config/sops/age)
   cp ~/.config/sops/age/keys.txt ($x | path join home/bf/.config/sops/age/keys.txt)
   nix run github:nix-community/nixos-anywhere -- --flake .#devil --target-host debian@devil.vsos.ethz.ch -i ~/.ssh/vsos-install --extra-files $x --chown /home/bf 1000:100
   rm -r $x; rm ~/.ssh/vsos-install ~/.ssh/vsos-install.pub
   ```
3. Watch the reboot on the serial console: `ssh devil@sshportal.sos.ethz.ch`, option "Attach".

## 2. Tailscale (bf)

The old devil keeps the tailnet name `devil` (its opencode and Rex URLs) until it is gone. The
VM joins as `devil-new`. Serial console (`ssh devil@sshportal.sos.ethz.ch`), log in as `bf`:

```sh
sudo tailscale up --ssh --accept-routes --accept-dns --hostname=devil-new --advertise-tags=tag:devil
```

Open the printed link and approve; disable key expiry for `devil-new`. Check from anti:
`ssh bf@devil-new hostname` prints `devil`.

## 3. Homes (bf, one command on anti)

anti reaches both machines as bf, and bf has passwordless sudo on both, so the copy streams
through anti: no tailnet policy change. uids are pinned (bf 1000, ai 1001). Caches and the
Nix profile links stay out (the VM has its own).

```nu
ssh bf@devil "sudo tar -C /home --numeric-owner --exclude=.cache --exclude=.nix-profile --exclude=.local/state/nix --exclude=.local/state/home-manager -czpf - bf ai" | ssh bf@devil-new "sudo tar -C /home --numeric-owner -xzpf -"
ssh bf@devil-new "sudo systemctl reboot"
```

## 4. Switch over (done 2026-12-16)

- bf removed the old `devil` node from the tailnet and renamed the VM:
  `sudo tailscale set --hostname=devil`. Serve config is per hostname: after a rename,
  `sudo tailscale serve reset`, then restart `rex-tailscale-serve` and
  `tailscale-serve-opencode`.
- Tailnet policy: `tag:devil` reaches `oci:6443` (ai's kubectl), the gateway
  `10.10.20.128:443` (`*.internal`) and AGH `10.10.20.153:53` (split DNS), nothing else.
- infra v1.130.0: the Deployment, PVC (data wiped), GHCR secret, `opencode.internal` and
  the Kata RuntimeClass are gone. ns `devil` and `rbac.yaml` stay: they hold ai's
  cluster access (`ai-token`, omni `ai.sops.yaml`). Do not delete the namespace.
- omni: `hosts/devil-old.nix` and `features/kata.nix` are gone; `features/tailscale.nix`
  is the VM's kernel Tailscale.
- The `.private` dirs of ai's repos (apex, glob, infra, omni) were copied from the old PV.
- infra v1.130.1: rzbl runs without the Kata extension.
- Left for bf: delete the GHCR package `devil`; restic backup of `/home` (Garage key in
  omni sops).
