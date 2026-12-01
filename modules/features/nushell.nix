{
  flake.modules.homeManager.default =
    { config, lib, ... }:
    {
      programs.nushell = {
        enable = true;
        settings = {
          edit_mode = "vi";
          show_banner = false;
          table.mode = "markdown";
        };
        extraConfig = lib.mkMerge [
          ''
            # ctrl-l clears the scrollback too, not only the screen (Cmd-K in
            # Zed sends it, editor.nix)
            $env.config.keybindings ++= [{
              name: clear_scrollback
              modifier: control
              keycode: char_l
              mode: [emacs vi_insert vi_normal]
              event: { send: ClearScrollback }
            }]
          ''
          # after the features' own config, so the user module can override it
          (lib.mkOrder 1400 ''
            use user *
          '')
        ];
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
