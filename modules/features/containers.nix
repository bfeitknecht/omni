{
  # Containers on NixOS: podman, rootless by default, with `docker` as an
  # alias for scripts and READMEs that call docker. On macOS, OrbStack
  # (cask) is the docker. NixOS gives every normal user its subuid and subgid
  # range, so rootless works without more config.
  flake.modules.nixos.containers =
    { pkgs, ... }:
    {
      virtualisation.podman = {
        enable = true;
        # the `docker` command runs podman. No root socket
        # (dockerSocket): anyone who can reach it is root, the sandbox too
        dockerCompat = true;
        # containers in one compose network find each other by name
        defaultNetwork.settings.dns_enabled = true;
        # weekly `podman system prune`: old images and stopped containers
        autoPrune.enable = true;
      };
      # short image names (`alpine`, `user/app:tag`) come from Docker Hub,
      # as with docker; without this podman refuses them
      virtualisation.containers.registries.settings.unqualified-search-registries = [ "docker.io" ];
      environment.systemPackages = [ pkgs.podman-compose ];
    };
}
