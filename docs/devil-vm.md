# devil on VSOS: the move off rzbl

devil leaves the cluster (Kata VM on rzbl) and becomes a plain NixOS VM on VSOS (SOSETH,
Proxmox at ETH). Host config: `modules/hosts/devil-vsos.nix` (flake name `devil`). The Kata devil
is `devil-old` (`modules/hosts/devil-old.nix`); nobody switches it any more. VM: 4 vCPU, 8 GB RAM, 64 GB SSD (`sda`), 512 MB swap disk (`sdb`), UEFI, static
`192.33.91.34/24` and `2001:67c:10ec:49c3::8b/118`.

Commands are nushell. "old devil" is the Kata devil, "VM" is `devil.vsos.ethz.ch`.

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

1. Admin console > Machines: rename the old devil to `devil-old` (its Rex and opencode URLs
   become `devil-old.tailac5960.ts.net` until it is off).
2. Serial console: log in as `bf` (the devil password), then:
   ```sh
   sudo tailscale up --ssh --accept-routes --accept-dns --hostname=devil --advertise-tags=tag:devil
   ```
   Open the printed link and approve. Disable key expiry for the new `devil`.
3. Check from anti: `ssh bf@devil hostname` prints `devil`.

## 3. Homes (bf and the agent)

devil may not reach other hosts. For the copy only, add to the tailnet policy:

- `grants`: `{ "src": ["tag:devil"], "dst": ["tag:devil"], "ip": ["tcp:22"] }`
- `ssh`: `{ "action": "accept", "src": ["tag:devil"], "dst": ["tag:devil"], "users": ["bf", "ai"] }`

Then, on the old devil:

```nu
# bf
rsync -aHAX --info=progress2 --exclude .cache ~/ bf@devil:
```

The agent copies `/home/ai` the same way as `ai`. Remove both policy entries after the copy.

## 4. Switch over (agent, bf says yes)

1. infra: devil Deployment to 0 replicas (the old devil stops; its PVC stays a week as the
   rollback).
2. Delete everything of the old devil: omni `hosts/devil-old.nix` and `features/kata.nix`,
   infra `applications/devil`, its PVC, and the Kata parts on rzbl.
3. Later: restic backup of `/home` to Garage (needs a Garage key in omni sops: bf).
