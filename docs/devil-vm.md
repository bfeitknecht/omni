# devil on VSOS: the move off rzbl

devil leaves the cluster (Kata VM on rzbl) and becomes a plain NixOS VM on VSOS (SOSETH,
Proxmox at ETH). Host config: `modules/hosts/devil-vsos.nix` (flake name `devil`). The Kata devil
is `devil-old` (`modules/hosts/devil-old.nix`); nobody switches it any more. VM: 4 vCPU, 8 GB RAM, 64 GB SSD (`sda`), 512 MB swap disk (`sdb`), UEFI, static
`192.33.91.34/24` and `2001:67c:10ec:49c3::8b/118`.

Commands are nushell. "old devil" is the Kata devil, "VM" is `devil.vsos.ethz.ch`.

## Status (2026-12-16)

Done: install (nixos-anywhere), Tailscale as `devil-new`, homes copied (bf 469 MB, ai 1.3 GB;
over the plain internet with a one-time age key and socat, because the old devil's userspace
Tailscale managed only ~3 Mbit/s). Left: step 4 (switch over, delete the old devil).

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

## 4. Switch over and delete the old devil

State at handoff (2026-12-16, written by the agent on the old devil): the VM runs as
`devil-new` with both homes; infra and omni are clean and pushed (infra v1.129.0 live, branch
`tangled` merged and deleted). bf now removes the old `devil` machine in the Tailscale admin
console and runs `sudo tailscale set --hostname=devil` on the VM. The agent on the new devil
continues here and needs the admin token (`agent kube admin` on anti).

**Keep** (the agents' cluster access): infra `applications/devil/namespace.yaml` and
`rbac.yaml` (ServiceAccounts `ai`, `ai-admin`, Secret `ai-token`; omni `ai.sops.yaml` holds
that token). Deleting the namespace revokes the token. Do not delete ns `devil`.

**Delete in infra** (one commit, then release; admin token for the cluster steps):

1. `applications/devil/`: `deployment.yaml`, `pvc.yaml`, `opencode-internal.yaml`,
   `ghcr.sops.yaml` (and their lines in its `kustomization.yaml`). Keep namespace and RBAC.
2. `opencode.internal` in `infrastructure/ingress/traefik/certificates.yaml`.
3. `infrastructure/kata/` and its Kustomization in `cluster/infrastructure.yaml`; the
   `devil +kata` dependency in `cluster/applications.yaml`.
4. Talos: `talos/patches/node/rzbl/08-kata.yaml`, `siderolabs/kata-containers` in
   `talos/schematic.rzbl.yaml`; `just fmt` (fingerprint); bf runs `just talos` (rzbl reboots).
5. After the release: the devil PVC/PV (check reclaim policy; Retain = delete the PV and wipe
   its directory on rzbl `/var/mnt/storage-nvme0`, like the Forgejo PV), and any orphan
   `qemu` on rzbl (`talosctl -n 10.10.20.11 ps | grep qemu`, bf).
6. spindle: raise `SPINDLE_MICROVM_PIPELINES_MAX_TOTAL_MEMORY_MIB` (4608 -> 9216) and the pod
   memory limit (6Gi -> 11Gi): rzbl has the room now.
7. Comments that name devil as a pod: `network/cilium/cilium.yaml` (socketLB note),
   `placement/coredns-config.yaml`, `components/internal-allowlist/middleware.yaml`.
8. Docs: AGENTS.md (devil, Kata memory and Kata pod traps, apps list, dependency tree),
   docs/COMPONENTS.md (devil, kata, rzbl memory notes), OPERATIONS.md section 5, atlas
   (devil service, PVS, SECRETS, topology box, DONE line), ROADMAP.

**Delete in omni:** `modules/hosts/devil-old.nix`, `modules/features/kata.nix`, the
Kata-only notes in `features/tailscale.nix` (userspace networking, `/nix/var/lib/tailscale`:
the VM overrides them in `hosts/devil-vsos.nix`; fold that into the module), README and
`docs/bootstrap.md` (Kata bootstrap), this status block.

**bf, outside git:** GHCR package `devil` (private image of the old devil): delete.

Open after the move (not part of it): restic backup of `/home` (Garage key in omni sops, bf);
the SHA-256 rehash (omni ROADMAP plan, needs the repos on tangled.org and ai's push key on
bf's Tangled profile); LiteLLM provider keys (infra atlas `litellm-owner`); knot master key
offline copy.
