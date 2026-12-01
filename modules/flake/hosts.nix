# A host is `hosts.<name>.system` plus the modules that carry its name:
# flake.modules.{nixos,darwin,homeManager}.<name>. The class follows the system.
# Every host also gets its class's `default` and homeManager.default. The
# system and the standalone home (`nh home switch`) import the same home modules.
{
  inputs,
  config,
  lib,
  ...
}:
let
  inherit (config) username;
  inherit (config.flake) modules;

  isDarwin = host: lib.hasSuffix "-darwin" host.system;

  homeModules = name: [
    modules.homeManager.default
    (modules.homeManager.${name} or { })
  ];

  mkSystem =
    class: builder: name: host:
    builder {
      modules = [
        modules.${class}.default
        modules.${class}.${name}
        {
          nixpkgs.hostPlatform = host.system;
          networking.hostName = name;
          home-manager.users.${username}.imports = homeModules name;
        }
      ];
    };

  mkHome =
    name: os:
    lib.nameValuePair "${username}@${name}" (
      inputs.home-manager.lib.homeManagerConfiguration {
        inherit (os) pkgs;
        modules = homeModules name ++ [
          {
            home = {
              inherit username;
              homeDirectory = os.config.users.users.${username}.home;
            };
          }
        ];
      }
    );

  nixos = lib.mapAttrs (mkSystem "nixos" inputs.nixpkgs.lib.nixosSystem) (
    lib.filterAttrs (_: host: !isDarwin host) config.hosts
  );
  darwin = lib.mapAttrs (mkSystem "darwin" inputs.nix-darwin.lib.darwinSystem) (
    lib.filterAttrs (_: isDarwin) config.hosts
  );
in
{
  options.hosts = lib.mkOption {
    type = lib.types.lazyAttrsOf (
      lib.types.submodule { options.system = lib.mkOption { type = lib.types.str; }; }
    );
    default = { };
  };

  config.flake = {
    nixosConfigurations = nixos;
    darwinConfigurations = darwin;
    homeConfigurations = lib.mapAttrs' mkHome (nixos // darwin);
  };
}
