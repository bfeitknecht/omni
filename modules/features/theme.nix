{
  # How every tool gets its colours. One rule: shells and CLI tools use the 16
  # ANSI colours only, never hex. The frontend (Ghostty, Rex, Zed's terminal)
  # maps the 16 to its theme, light or dark, so everything follows the
  # system appearance from one place.
  # Ghostty and Rex use their built-in themes (Builtin Dark, Builtin Light).
  # Zed uses "ANSI Dark" and "ANSI Light" (below): the same 16 colours.
  flake.modules.homeManager.default =
    { lib, pkgs, ... }:
    let
      # Ghostty's Builtin Dark and Builtin Light (iTerm2-Color-Schemes):
      # ANSI 0-15, background, foreground
      ghostty = {
        dark = {
          ansi = [
            "000000"
            "bb0000"
            "00bb00"
            "bbbb00"
            "0d0dc8"
            "bb00bb"
            "00bbbb"
            "bbbbbb"
            "555555"
            "ff5555"
            "55ff55"
            "ffff55"
            "5555ff"
            "ff55ff"
            "55ffff"
            "ffffff"
          ];
          bg = "000000";
          fg = "bbbbbb";
        };
        light = {
          ansi = [
            "000000"
            "bb0000"
            "00bb00"
            "bbbb00"
            "0000bb"
            "bb00bb"
            "00bbbb"
            "bbbbbb"
            "555555"
            "ff5555"
            "2fd92f"
            "bfbf15"
            "5555ff"
            "ff55ff"
            "22cccc"
            "ffffff"
          ];
          bg = "ffffff";
          fg = "000000";
        };
      };

      # The base16 slots as ANSI colours, roles as in the base16 Zed
      # extension (Da One Black, One Light). Surfaces are ANSI greys with
      # alpha. Dark blue (0d0dc8) is unreadable on black: functions take
      # bright blue (12) there.
      base16 =
        appearance:
        let
          inherit (ghostty.${appearance}) ansi bg fg;
          c = i: builtins.elemAt ansi i;
          dark = appearance == "dark";
          grey = if dark then c 8 else c 7;
        in
        {
          base00 = bg;
          base01 = "${grey}40";
          base02 = "${grey}80";
          base03 = c 8;
          base04 = if dark then c 7 else c 8;
          base05 = fg;
          base06 = if dark then c 15 else c 0;
          base07 = if dark then c 15 else c 0;
          base08 = c 1;
          base09 = c 9;
          base0A = c 3;
          base0B = c 2;
          base0C = c 6;
          base0D = if dark then c 12 else c 4;
          base0E = c 5;
        };

      zedTheme =
        appearance:
        let
          inherit (ghostty.${appearance}) ansi bg fg;
          b = lib.mapAttrs (_: v: "#${v}") (base16 appearance);
          c = i: "#${builtins.elemAt ansi i}";
          syntax = color: { inherit color; };
          status = name: color: {
            ${name} = color;
            "${name}.background" = b.base00;
            "${name}.border" = color;
          };
          names = [
            "black"
            "red"
            "green"
            "yellow"
            "blue"
            "magenta"
            "cyan"
            "white"
          ];
        in
        {
          name = "ANSI ${if appearance == "dark" then "Dark" else "Light"}";
          inherit appearance;
          style = {
            border = b.base02;
            "border.variant" = b.base02;
            background = b.base00;
            "surface.background" = b.base00;
            "elevated_surface.background" = b.base00;
            "element.background" = b.base01;
            "element.hover" = b.base02;
            "element.selected" = b.base02;
            "ghost_element.hover" = b.base01;
            "ghost_element.selected" = b.base02;
            "drop_target.background" = b.base02;
            text = b.base05;
            "text.muted" = b.base04;
            "text.placeholder" = b.base03;
            "text.disabled" = b.base03;
            "text.accent" = b.base0C;
            "status_bar.background" = b.base00;
            "title_bar.background" = b.base00;
            "title_bar.inactive_background" = b.base01;
            "toolbar.background" = b.base00;
            "tab_bar.background" = b.base00;
            "tab.inactive_background" = b.base01;
            "tab.active_background" = b.base00;
            "search.match_background" = b.base02;
            "panel.background" = b.base00;
            "panel.focused_border" = b.base02;
            "scrollbar.thumb.background" = b.base02;
            "scrollbar.thumb.hover_background" = b.base03;
            "scrollbar.thumb.border" = b.base02;
            "scrollbar.track.background" = b.base00;
            "editor.foreground" = b.base05;
            "editor.background" = b.base00;
            "editor.gutter.background" = b.base00;
            "editor.subheader.background" = b.base00;
            "editor.active_line.background" = b.base01;
            "editor.line_number" = b.base03;
            "editor.active_line_number" = b.base06;
            "editor.wrap_guide" = b.base01;
            "editor.active_wrap_guide" = b.base03;
            "editor.document_highlight.read_background" = b.base01;
            "editor.document_highlight.write_background" = b.base01;
            "link_text.hover" = b.base0C;
            # the terminal: exactly Ghostty's 16
            "terminal.background" = "#${bg}";
            "terminal.foreground" = "#${fg}";
            "terminal.bright_foreground" = b.base07;
          }
          // lib.listToAttrs (
            lib.imap0 (i: n: lib.nameValuePair "terminal.ansi.${n}" (c i)) names
            ++ lib.imap0 (i: n: lib.nameValuePair "terminal.ansi.bright_${n}" (c (i + 8))) names
          )
          // status "conflict" b.base0A
          // status "created" b.base0B
          // status "deleted" b.base08
          // status "error" b.base08
          // status "hidden" b.base03
          // status "hint" b.base05
          // status "ignored" b.base03
          // status "info" b.base0C
          // status "modified" b.base0D
          // status "renamed" b.base0A
          // status "success" b.base0B
          // status "unreachable" b.base0A
          // status "warning" b.base0A
          // {
            players = [
              {
                cursor = b.base05;
                selection = b.base02;
              }
            ];
            syntax = {
              attribute = syntax b.base0D;
              boolean = syntax b.base09;
              comment = syntax b.base03 // {
                font_style = "italic";
              };
              "comment.doc" = syntax b.base03 // {
                font_style = "italic";
              };
              constant = syntax b.base09;
              constructor = syntax b.base08;
              emphasis = syntax b.base08 // {
                font_style = "italic";
              };
              "emphasis.strong" = syntax b.base08 // {
                font_weight = 700;
              };
              function = syntax b.base0D;
              keyword = syntax b.base0E;
              label = syntax b.base0A;
              link_text = syntax b.base08;
              link_uri = syntax b.base08;
              number = syntax b.base09;
              punctuation = syntax b.base05;
              "punctuation.bracket" = syntax b.base05;
              "punctuation.delimiter" = syntax b.base05;
              "punctuation.list_marker" = syntax b.base05;
              "punctuation.special" = syntax b.base05;
              string = syntax b.base0B;
              "string.escape" = syntax b.base09;
              "string.regex" = syntax b.base0B;
              "string.special" = syntax b.base0B;
              "string.special.symbol" = syntax b.base0B;
              tag = syntax b.base08;
              "text.literal" = syntax b.base0B;
              title = syntax b.base0A;
              type = syntax b.base0A;
              variable = syntax b.base08;
              "variable.special" = syntax b.base08 // {
                font_style = "italic";
              };
            };
          };
        };
    in
    {
      # Zed follows the system appearance, like Ghostty and Rex
      programs.zed-editor.themes.ansi = {
        "$schema" = "https://zed.dev/schema/themes/v0.2.0.json";
        name = "ANSI";
        author = "omni";
        themes = [
          (zedTheme "dark")
          (zedTheme "light")
        ];
      };
      programs.zed-editor.userSettings.theme = {
        mode = "system";
        dark = "ANSI Dark";
        light = "ANSI Light";
      };

      # bat (cat, man, yazi/television previews) and delta (git diffs) highlight in ANSI.
      programs.bat.config.theme = "ansi";
      programs.delta.options.syntax-theme = "ansi";

      # LS_COLORS for ls, eza, fd, yazi: vivid's ANSI theme. Called by store
      # path (HM's vivid module calls a bare `vivid`, which breaks nushell
      # when the profile is not on PATH yet); generating it at build time
      # would need a builder of each host's platform during evaluation.
      # zsh: in the command-line block below.
      programs.nushell.extraEnv = ''
        $env.LS_COLORS = (^${pkgs.vivid}/bin/vivid generate ansi)
      '';

      # Command line in both shells: ANSI indices only, never hex. Unknown/incomplete
      # command red bold (1), existing command green (2), keywords/strings/redirs yellow (3),
      # globs blue (4), variables in strings cyan (6), paths underlined, comments/hints
      # bright black (8), rest foreground.
      # zsh: zsh-syntax-highlighting and zsh-autosuggestions (zimfw). Set
      # after zimfw's init (order 1500; zim is at 960, zsh.nix).
      programs.zsh.initContent = lib.mkOrder 1500 ''
        typeset -gA ZSH_HIGHLIGHT_STYLES
        ZSH_HIGHLIGHT_STYLES=(
          default                       none
          unknown-token                 fg=1,bold
          reserved-word                 fg=3
          alias                         fg=2
          suffix-alias                  fg=2,underline
          global-alias                  fg=6
          builtin                       fg=2
          function                      fg=2
          command                       fg=2
          precommand                    fg=2,underline
          hashed-command                fg=2
          arg0                          fg=2
          autodirectory                 fg=2,underline
          commandseparator              none
          redirection                   fg=3
          path                          underline
          path_pathseparator            underline
          path_prefix                   underline
          globbing                      fg=4
          history-expansion             fg=4
          single-hyphen-option          none
          double-hyphen-option          none
          single-quoted-argument        fg=3
          double-quoted-argument        fg=3
          dollar-quoted-argument        fg=3
          back-quoted-argument          none
          rc-quote                      fg=6
          dollar-double-quoted-argument fg=6
          back-double-quoted-argument   fg=6
          back-dollar-quoted-argument   fg=6
          command-substitution-delimiter none
          process-substitution-delimiter none
          assign                        none
          named-fd                      none
          numeric-fd                    none
          comment                       fg=8
        )
        ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=8'

        export LS_COLORS="$(${pkgs.vivid}/bin/vivid generate ansi)"
      '';

      # nushell: the shapes (command line) and the value colours (tables),
      # in named ANSI colours. dark_gray is bright black (8). Resolved
      # externals get their own shape, so an unknown command stays red.
      programs.nushell.extraConfig = lib.mkOrder 500 ''
        $env.config.highlight_resolved_externals = true
        $env.config.color_config = ($env.config.color_config | merge {
          shape_garbage: { fg: red attr: b }
          shape_external: { fg: red attr: b }
          shape_external_resolved: green
          shape_internalcall: green
          shape_custom: green
          shape_keyword: yellow
          shape_externalarg: default
          shape_string: yellow
          shape_string_interpolation: cyan
          shape_raw_string: yellow
          shape_redirection: yellow
          shape_int: default
          shape_float: default
          shape_bool: default
          shape_nothing: default
          shape_binary: default
          shape_datetime: default
          shape_filepath: { attr: u }
          shape_directory: { attr: u }
          shape_globpattern: blue
          shape_flag: default
          shape_operator: default
          shape_pipe: default
          shape_variable: default
          shape_vardecl: default
          shape_signature: default
          hints: dark_gray
          string: default
          int: cyan
          float: cyan
          bool: cyan
          nothing: dark_gray
          date: magenta
          duration: cyan
          filesize: cyan
          range: cyan
          binary: cyan
          header: { fg: default attr: b }
          row_index: dark_gray
          separator: dark_gray
          empty: dark_gray
        })
      '';
    };
}
