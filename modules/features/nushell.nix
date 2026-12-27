{
  flake.modules.homeManager.default =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      programs.nushell = {
        enable = true;
        # nixpkgs has 0.117. Remove the override when it has 0.118.
        package =
          if lib.versionAtLeast pkgs.nushell.version "0.118.0" then
            pkgs.nushell
          else
            pkgs.nushell.overrideAttrs (_: rec {
              version = "0.118.0";
              src = pkgs.fetchFromGitHub {
                owner = "nushell";
                repo = "nushell";
                tag = version;
                hash = "sha256-DdOtEMsPtjeKjaywPPIncMerh2obOda1AKGTJFK92Kc=";
              };
              patches = [ ];
              cargoDeps = pkgs.rustPlatform.fetchCargoVendor {
                inherit src;
                name = "nushell-${version}";
                hash = "sha256-1qEJoOjA+OjSn6dMWnyIjbCkl91citQjCDz7XL4jvfY=";
              };
              doCheck = false;
            });
        settings = {
          edit_mode = "vi";
          show_banner = false;
          # close brackets and quotes
          auto_pairs.enable = true;
          table.mode = "markdown";
          # rm moves to the system trash (macOS: the Finder Trash; Linux:
          # ~/.local/share/Trash). `rm -p` deletes for good.
          rm.always_trash = true;
        };
        # after the features' own config, so the user module can override it
        extraConfig = lib.mkOrder 1400 ''
          # abbreviation, not alias: expands on space/enter
          $env.config.abbreviations.nv = "nvim"
          use user *
        '';
      };

      # config.nu does `use user *`: an empty mod.nu when there is none. HM
      # never owns it, so runtime edits in ~/.config/nushell/user/ survive
      # switches. Early in the activation: a later failing step must not
      # leave nushell without it.
      home.activation.omniNushellUserModule =
        lib.hm.dag.entryBetween [ "linkGeneration" ] [ "writeBoundary" ]
          ''
            run mkdir -p "${config.xdg.configHome}/nushell/user"
            [ -e "${config.xdg.configHome}/nushell/user/mod.nu" ] || \
              run touch "${config.xdg.configHome}/nushell/user/mod.nu"
          '';
    };
}
