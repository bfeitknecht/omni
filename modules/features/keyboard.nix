{
  # Karabiner-Elements (cask on anti) reads ~/.config/karabiner/karabiner.json.
  # A writable copy, not a store link: Karabiner's settings window demands
  # write access, and a save replaces a link with a file. Every switch puts
  # this config back.
  # Dead keys of the Swiss German layout (ANSI keyboard): `equal_sign` is ^
  # (shift: `, option: ´), option+n is ~, `close_bracket` is ¨ (left dead).
  # A dead key followed by spacebar commits its literal character, so: alone
  # -> char, with left_control -> stays dead (accents).
  flake.modules.homeManager.keyboard =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      hexSettings = pkgs.writeText "hex-settings.json" (
        builtins.toJSON {
          dictation_hotkey = "fn";
          shortcut_mode = "hold";
          "labs.live_text" = true;
          double_tap_lock = false;
          double_tap_only = false;
          # Open the microphone only while Fn is held: no orange dot when idle.
          release_microphone_while_idle = true;
          # Without a Dock icon, Hex also stays out of Cmd-Tab.
          show_dock_icon = false;
          "labs.hide_menu_bar_icon" = true;
        }
      );
      deadKeys = [
        {
          key = "equal_sign"; # ^
          held = [ ];
          send = [ ];
        }
        {
          key = "equal_sign"; # `
          held = [ "shift" ];
          send = [ "left_shift" ];
        }
        {
          key = "equal_sign"; # ´ (right option: dinky's resize)
          held = [ "left_option" ];
          send = [ "left_option" ];
        }
        {
          key = "n"; # ~
          held = [ "option" ];
          send = [ "left_option" ];
        }
      ];
      deadKey =
        {
          extra ? [ ],
          after ? [ ],
        }:
        d: {
          type = "basic";
          from = {
            key_code = d.key;
            modifiers = {
              mandatory = d.held ++ extra;
              optional = [ "caps_lock" ];
            };
          };
          to = [
            {
              key_code = d.key;
              modifiers = d.send;
            }
          ]
          ++ after;
        };
      # left_control+key: the plain dead key
      dead = deadKey { extra = [ "left_control" ]; };
      # the key alone: its literal character
      undead = deadKey { after = [ { key_code = "spacebar"; } ]; };
      karabiner = pkgs.writeText "karabiner.json" (
        builtins.toJSON {
          global = {
            # upgrades come from the switch (features/homebrew.nix)
            check_for_updates = false;
            enable_notification_window = false;
            show_in_menu_bar = false;
          };
          profiles = [
            {
              name = "config";
              selected = true;
              virtual_hid_keyboard = {
                keyboard_type_v2 = "ansi";
                indicate_sticky_modifier_keys_state = false;
              };
              complex_modifications.rules = [
                {
                  description = "dead keys ^ ` ´ ~ type their character alone, stay dead with left_control (¨ stays dead)";
                  manipulators = map dead deadKeys ++ map undead deadKeys;
                }
                {
                  description = "shift+physical quote/semicolon/open_bracket to Ü Ö Ä (ANSI keyboard, Swiss layout)";
                  manipulators =
                    map
                      (m: {
                        type = "basic";
                        from = {
                          key_code = m.from;
                          modifiers = {
                            mandatory = [ "shift" ];
                            optional = [ "any" ];
                          };
                        };
                        to = [
                          { key_code = "close_bracket"; }
                          {
                            key_code = m.letter;
                            modifiers = [ "left_shift" ];
                          }
                        ];
                      })
                      [
                        {
                          from = "quote";
                          letter = "a";
                        }
                        {
                          from = "semicolon";
                          letter = "o";
                        }
                        {
                          from = "open_bracket";
                          letter = "u";
                        }
                      ];
                }
                {
                  description = "tap caps_lock to escape, hold caps_lock to left_control";
                  manipulators = [
                    {
                      type = "basic";
                      from = {
                        key_code = "caps_lock";
                        modifiers.optional = [ "any" ];
                      };
                      to = [ { key_code = "left_control"; } ];
                      to_if_alone = [ { key_code = "escape"; } ];
                    }
                  ];
                }
                {
                  description = "alt+spacebar to spacebar (accents need option on the letter keys)";
                  manipulators =
                    map
                      (option: {
                        type = "basic";
                        from = {
                          key_code = "spacebar";
                          modifiers = {
                            mandatory = [ option ];
                            optional = [
                              "left_shift"
                              "right_shift"
                            ];
                          };
                        };
                        to = [ { key_code = "spacebar"; } ];
                      })
                      [
                        "left_option"
                        "right_option"
                      ];
                }
              ];
            }
          ];
        }
      );
    in
    {
      # Hex owns its settings file. Apply only these settings.
      home.activation.hex = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        hex=/Applications/Hex.app/Contents/MacOS/hex
        if [[ -x "$hex" ]]; then
          run "$hex" settings apply ${hexSettings}
        else
          echo "After installing Hex, run: hex settings apply ${hexSettings}"
        fi
      '';

      # after linkGeneration: it removes the old store link
      home.activation.karabiner = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
        run install -D -m 600 ${karabiner} "${config.xdg.configHome}/karabiner/karabiner.json"
      '';
    };
}
