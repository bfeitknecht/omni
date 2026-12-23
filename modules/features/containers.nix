{
  # Use rootless Podman on NixOS and OrbStack on macOS.
  flake.modules.nixos.default =
    { pkgs, ... }:
    {
      virtualisation.podman = {
        enable = true;
        # Expose the CLI alias only. Access to a root socket grants root privileges.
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
