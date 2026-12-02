{ inputs, ... }: {
  flake.modules.homeManager.default =
    { lib, pkgs, ... }:
    {
      # nvf renamed homeManagerModules to homeModules (2026-11 lock bump warning)
      imports = [ inputs.nvf.homeModules.default ];

      programs.nvf = {
        enable = true;
        defaultEditor = true;

        settings.vim = {
          viAlias = false;
          vimAlias = true;
          lineNumberMode = "relNumber";
          searchCase = "smart";
          undoFile.enable = true;
          lsp.enable = true;
        };
      };

      # darwin (anti): Zed for VISUAL (git commit, crontab -e, ...);
      # EDITOR stays nvim for terminal-only use.
      # The cask's CLI, full path: nushell does not load Homebrew's PATH.
      home.sessionVariables = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
        VISUAL = "/opt/homebrew/bin/zed --wait";
      };

      # darwin: Zed is the default app for plain text. GUI apps do not read
      # VISUAL: Ghostty's Settings (Cmd-,) runs `open -t` on its config,
      # and that opens the plain-text handler (TextEdit before this).
      home.activation.zedPlainText = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin (
        lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          run ${lib.getExe pkgs.duti} -s dev.zed.Zed public.plain-text all \
            || warnEcho "duti: Zed is not the plain-text handler (is Zed installed?)"
        ''
      );

      # The language servers and formatters for every project, also without a
      # dev shell, on PATH. Zed takes them from there before it downloads its
      # own: those are prebuilt and do not start on NixOS (devil), and Node.js
      # here is the one Zed's npm-based servers and prettier run on. A repo's
      # flake can pin other versions; its .zed/settings.json picks its formatter.
      home.packages = with pkgs; [
        nodejs
        prettier
        # markdown
        marksman
        # shell
        bash-language-server
        shellcheck
        shfmt
        # HTML, CSS, JSON
        vscode-langservers-extracted
        # JS, TS
        typescript-language-server
        typescript
        yaml-language-server
        # TOML
        taplo
        typst
        tinymist
        lua-language-server
        just-lsp
        dockerfile-language-server
      ];

      # Zed: app from the homebrew cask on darwin; HM writes only user settings (merged
      # into Zed's own file; agent servers and SSH hosts stay there). Per project:
      # .zed/settings.json.
      programs.zed-editor = {
        enable = true;
        package = null;
        # Nix (nil and nixfmt: features/nix.nix); Zed has the rest built in
        extensions = [
          "nix"
          "toml"
          "html"
          "typst"
          "just"
          "lua"
          "dockerfile"
          "nu"
        ];
        # Cmd-K in the terminal: Zed clears its buffer behind the shell's back,
        # so nushell (reedline) still has its old prompt row and jumps back
        # there on Enter. Send ctrl-l instead: the shell clears the screen,
        # keeps the scrollback and redraws its prompt itself.
        userKeymaps = [
          {
            context = "Terminal";
            bindings."cmd-k" = [
              "terminal::SendKeystroke"
              "ctrl-l"
            ];
          }
        ];
        userSettings = {
          # editor (from the old settings, .private/settings.json)
          vim_mode = true;
          vim.toggle_relative_line_numbers = true;
          which_key.enabled = false;
          # prettier where it knows the language (markdown, YAML, JSON, CSS,
          # HTML, JS, TS), else the language server
          format_on_save = "on";
          formatter = "auto";
          autosave = "on_focus_change";
          restore_on_startup = "last_session";
          on_last_window_closed = "quit_app";
          when_closing_with_no_tabs = "keep_window_open";
          cli_default_open_behavior = "existing_window";
          use_system_path_prompts = true;
          auto_signature_help = true;
          use_smartcase_search = true;
          soft_wrap = "editor_width";
          preferred_line_length = 100;
          show_wrap_guides = false;
          expand_excerpt_lines = 7;
          diff_view_style = "split";
          diagnostics.inline = {
            enabled = true;
            padding = 4;
          };
          scrollbar = {
            show = "auto";
            axes.horizontal = false;
          };
          toolbar.selections_menu = false;
          file_finder.include_ignored = "indexed";
          private_files = [ "**/*.secret" ];
          # AI edit predictions stay hidden until you hold alt (option);
          # "subtle" mode, no inline suggestions while typing
          edit_predictions.mode = "subtle";
          # the cask updates Zed (brew), not Zed itself
          auto_update = false;

          # fonts (anti's current settings)
          buffer_font_family = "CommitMono Nerd Font";
          buffer_font_size = 15;
          buffer_font_features.calt = false;
          ui_font_family = ".SystemUIFont";
          ui_font_size = 16;

          tabs = {
            file_icons = false;
            git_status = true;
          };
          tab_bar = {
            show_tab_bar_buttons = false;
            show_nav_history_buttons = false;
          };
          git_panel.dock = "left";
          lsp.nil.initialization_options.formatting.command = [ "nixfmt" ];
          bottom_dock_layout = "full";
          search.button = false;
          collaboration_panel.button = false;

          terminal = {
            font_family = "CommitMono Nerd Font";
            copy_on_select = true;
            show_count_badge = false;
            toolbar.breadcrumbs = false;
            scrollbar.show = "never";
            # Zed picks its terminal shell from the app's launchd env, which
            # can be stale; pin it, so `nom shell` lands in the styled zsh
            env = {
              SHELL = "/bin/zsh";
            };
          };
          telemetry = {
            diagnostics = false;
            metrics = false;
          };
        };
      };
    };
}
