{
  flake.modules.homeManager.default =
    { lib, pkgs, ... }:
    {
      programs.television = {
        enable = true;
        # nixpkgs looks for the man page in the wrong directory. Fixed in
        # nixpkgs 269d1c39d: remove this when nixos-unstable has it.
        package = pkgs.television.overrideAttrs (old: {
          postInstall =
            let
              target = "target/${pkgs.stdenv.hostPlatform.rust.cargoShortTarget}";
            in
            lib.replaceStrings [ "${target}/assets/" ] [ "${target}/release/assets/" ] old.postInstall;
        });
      };

      # nix-search-tv: a prebuilt index over nixpkgs, home-manager, NixOS,
      # darwin and NUR; feeds television's `tv nix` channel
      programs.nix-search-tv = {
        enable = true;
        enableTelevisionIntegration = true;
      };

      # ctrl-f: pick with tv into the command line. After the integrations:
      # tv's own zsh hook must not take the key back.
      programs.zsh.initContent = lib.mkOrder 1400 ''
        tv-search() {
          local sel
          sel=$(command tv)
          [[ -n "$sel" ]] && BUFFER+="$sel"
          zle redisplay
        }
        zle -N tv-search
        bindkey '^F' tv-search
      '';
      programs.nushell.extraConfig = ''
        def tv_search [] {
          let sel = (^tv | str trim)
          if ($sel | is-not-empty) {
            commandline edit --append $sel
          }
        }
        $env.config.keybindings ++= [{
          name: tv_search
          modifier: control
          keycode: char_f
          mode: [emacs vi_insert vi_normal]
          event: { send: executehostcommand, cmd: "tv_search" }
        }]
      '';
    };
}
