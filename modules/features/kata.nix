{ inputs, ... }:
let
  containers = "/var/lib/containers-storage";
in
{
  # NixOS as a container image inside a Kata VM (the infra repository runs it)
  flake.modules.nixos.kata =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      users = lib.attrNames (lib.filterAttrs (_: u: u.isNormalUser) config.users.users);
    in
    {
      imports = [ "${inputs.nixpkgs}/nixos/modules/profiles/docker-container.nix" ];

      # flake-only image: no bundled nixpkgs channel
      system.installer.channel.enable = false;

      # The docker-container profile's registration unit hangs: lix's
      # nix-store --load-db waits in an epoll loop with no fds registered
      # in this container. It blocks the systemd job queue, so sshd
      # sessions and every later unit queue forever (the "devil freezes"
      # of 2026-11-22/23, on both nodes). The boot command already
      # registers the image store paths, so drop the unit.
      systemd.units."register-nix-paths.service".enable = lib.mkForce false;

      # kubelet bind-mounts /etc/hostname and /etc/hosts into container --
      # NixOS's etc activation cannot replace bind mounts and warns on every switch
      environment.etc."hostname".enable = false;
      environment.etc."hosts".enable = false;

      networking.useDHCP = false;
      networking.resolvconf.enable = false;
      # cluster DNS: kresd + knotd resolver Service (infra/kubernetes/applications/dns/)
      networking.nameservers = [ "10.96.0.53" ];

      # inside kata VM build sandbox cannot resolve DNS
      nix.settings.sandbox = false;

      # podman (features/containers.nix) in the Kata container. Two gaps:
      #  - /dev has only the basic nodes. The kernel has tun (rootless
      #    networking, pasta) and loop, so the service makes their nodes
      #    (tmpfiles skips /dev on a switch, so it cannot).
      #  - images do not unpack on virtiofs (/ and /home: "permission
      #    denied"), so they live in an ext4 file on the PVC (sparse,
      #    64G), loop-mounted here. Each normal user (bf, ai) gets a
      #    directory there, and rootless podman stores its images in it.
      systemd.services.containers-storage = {
        description = "device nodes and ext4 image for podman";
        wantedBy = [ "multi-user.target" ];
        unitConfig.RequiresMountsFor = [ "/home" ];
        path = [
          pkgs.coreutils
          pkgs.e2fsprogs
          pkgs.util-linux
        ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        script = ''
          node() { [ -e "$1" ] || mknod -m "$2" "$1" "$3" "$4" "$5"; }
          mkdir -p /dev/net
          node /dev/net/tun 0666 c 10 200
          node /dev/loop-control 0660 c 10 237
          for i in 0 1 2 3 4 5 6 7; do node "/dev/loop$i" 0660 b 7 "$i"; done

          img=/home/.containers.img
          mnt=${containers}
          if [ ! -e "$img" ]; then
            truncate -s 64G "$img"
            mkfs.ext4 -q "$img"
          fi
          mkdir -p "$mnt"
          mountpoint -q "$mnt" || mount -o loop "$img" "$mnt"
          for user in ${lib.escapeShellArgs users}; do
            install -d -o "$user" -g users -m 0700 "$mnt/$user"
          done
          # rootless podman warns when / is not a shared mount
          mount --make-rshared /
        '';
      };
      # podman expands $USER itself
      virtualisation.containers.storage.settings.storage.rootless_storage_path = "${containers}/$USER";
    };
}
