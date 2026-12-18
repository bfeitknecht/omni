# devil

devil is a plain NixOS VM on VSOS (SOSETH, Proxmox at ETH), outside the cluster since
2026-12-16. Host config: `modules/hosts/devil.nix`. VM: 4 vCPU, 8 GB RAM, 64 GB SSD
(`sda`), 512 MB swap disk (`sdb`), UEFI, static `192.33.91.34/24` and
`2001:67c:10ec:49c3::8b/118`. Serial console: `ssh devil@sshportal.sos.ethz.ch` (key
`~/.ssh/vsos` from sops, registered in vmwiz; `features/ssh.nix` sets it).

Commands are nushell. The migration off the Kata devil on rzbl (2026-12-16) is in git
history.

## Reinstall

nixos-anywhere boots an installer over Debian (kexec), partitions both disks (wipes them),
installs `devil` and reboots. Run it from an x86_64 Nix machine that holds devil's age key
(on the VM: `~/.config/sops/age/keys.txt` of bf). The VM needs the key for the bf password.

1. A one-time SSH key on the install machine, allowed on the VM through anti:
   ```nu
   # install machine (bf)
   ssh-keygen -t ed25519 -N "" -f ~/.ssh/vsos-install -C vsos-install
   cat ~/.ssh/vsos-install.pub
   # anti: paste the line from above in place of KEY
   "KEY" | ssh debian@devil.vsos.ethz.ch 'cat >> ~/.ssh/authorized_keys'
   ```
2. The age key goes along as an extra file, owned by bf (uid 1000):
   ```nu
   # install machine (bf)
   cd ~/Projects/omni; git pull
   let x = (mktemp -d)
   mkdir ($x | path join home/bf/.config/sops/age)
   cp ~/.config/sops/age/keys.txt ($x | path join home/bf/.config/sops/age/keys.txt)
   nix run github:nix-community/nixos-anywhere -- --flake .#devil --target-host debian@devil.vsos.ethz.ch -i ~/.ssh/vsos-install --extra-files $x --chown /home/bf 1000:100
   rm -r $x; rm ~/.ssh/vsos-install ~/.ssh/vsos-install.pub
   ```
3. Watch the reboot on the serial console: `ssh devil@sshportal.sos.ethz.ch`, option "Attach".

## Tailscale (bf)

Remove the old `devil` node from the tailnet first. Then, on the serial console, log in as
`bf`:

```sh
sudo tailscale up --ssh --accept-routes --accept-dns --hostname=devil --advertise-tags=tag:devil
```

Open the printed link and approve. Disable key expiry for `devil`. Check from anti:
`ssh bf@devil hostname` prints `devil`.

Serve config is per hostname: after a rename, `sudo tailscale serve reset`, then restart
`rex-tailscale-serve` and `tailscale-serve-opencode`.

## Notes

- Tailnet policy: `tag:devil` reaches `oci:6443` (ai's kubectl), the gateway
  `10.10.20.128:443` (`*.internal`) and AGH `10.10.20.153:53` (split DNS), nothing else.
- infra ns `devil` and `rbac.yaml` hold ai's cluster access (`ai-token`, omni
  `ai.sops.yaml`). Do not delete the namespace.
- ai (uid 1001) has `MemoryMax=5G` on `user-1001.slice`. On 2026-12-18 an ai `nix eval`
  took all RAM and swap, tailscaled starved, and devil needed a forced reboot.
- Left for bf: restic backup of `/home` (Garage key in omni sops).
