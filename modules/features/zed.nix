{
  flake.modules.homeManager.default =
    { lib, pkgs, ... }:
    {
      # darwin (anti): Zed for VISUAL (git commit, crontab -e, ...);
      # EDITOR stays nvim for terminal-only use.
      # The cask's CLI, full path: nushell does not load Homebrew's PATH.
      home.sessionVariables = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
        VISUAL = "/opt/homebrew/bin/zed --wait";
      };

      # Ghostty opens settings with `open -t`, which ignores VISUAL.
      home.activation.zedPlainText = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin (
        lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          run ${lib.getExe pkgs.duti} -s dev.zed.Zed public.plain-text all \
            || warnEcho "duti: Zed is not the plain-text handler (is Zed installed?)"
        ''
      );

      # Keep project settings in .zed/settings.json. For remote projects
      # the agent runs as ai on devil.
      programs.zed-editor.userSettings.ssh_connections = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin [
        {
          host = "devil";
          username = "ai";
          nickname = "ai@devil";
          projects = [ { paths = [ "/home/ai/Projects/omni" ]; } ];
        }
      ];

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
        # Send Ctrl-L so Nushell redraws its prompt. Clearing only the terminal
        # buffer leaves the shell pointing at the previous prompt row.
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
          vim_mode = true;
          vim.toggle_relative_line_numbers = true;
          which_key.enabled = false;
          # prettier where it knows the language (markdown, YAML, JSON, CSS,
          # HTML, JS, TS), else the language server
          format_on_save = "on";
          formatter = "auto";
          # no marksman: it writes ~/.dotnet (languages.nix)
          languages.Markdown.language_servers = [
            "!marksman"
            "..."
          ];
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
          };
          telemetry = {
            diagnostics = false;
            metrics = false;
          };
        };
      };
    };
}
