{ inputs, ... }:
let
  # The whole nvim config, as an nvf module. Built once as packages.nvim
  # (`nix run github:bfeitknecht/omni#nvim`); every home installs that package.
  # Calm: the 16 ANSI colours of the terminal (theme.nix), colour only for
  # state. Nerd Font icons where they help wayfinding (picker, oil, breadcrumbs,
  # statusline, which-key, completion); plain text where an icon is noise.
  # Plugins load lazily (nvf's lz.n)
  # unless they must be there at startup.
  nvim =
    { lib, pkgs, ... }:
    let
      inherit (lib.generators) mkLuaInline;
      key = mode: key: action: desc: {
        inherit mode key desc;
        action = mkLuaInline action;
        lua = true;
      };
    in
    {
      vim = {
        viAlias = false;
        # byte-code cache for Lua modules: faster start
        enableLuaLoader = true;
        vimAlias = true;

        # the tools the plugins call, also on a machine without them
        extraPackages = with pkgs; [
          ripgrep
          fd
          lazygit
          lazydocker
          # nvim-treesitter's health check wants it; the grammars come from Nix
          tree-sitter
        ];

        # ANSI colours: Ghostty (Rex, Zed) maps the 16 to Builtin Light or
        # Dark, so nvim follows the system appearance with no plugin
        theme.enable = false;
        options = {
          termguicolors = false;
          undofile = true;
          # yank and delete go to the system clipboard (pbcopy on macOS,
          # OSC 52 on devil: see the clipboard block below)
          clipboard = "unnamedplus";
          ignorecase = true;
          smartcase = true;
          number = true;
          relativenumber = true;
          cursorline = true;
          signcolumn = "yes";
          scrolloff = 8;
          splitright = true;
          splitbelow = true;
          laststatus = 3;
          showmode = false;
          # floats (hover, picker, which-key) stand out by their border, not
          # by a background colour
          winborder = "rounded";
        };
        globals.mapleader = " ";

        # nvf pins snacks 2.31.0, which calls the vim.uri_* functions that
        # 0.13 deprecates; nixpkgs has 2.32.0 (vim.uri). Remove when nvf
        # pins 2.32.0 or newer.
        pluginOverrides.snacks-nvim = pkgs.vimPlugins.snacks-nvim;

        # nvim's default scheme in ANSI mode uses the bright colours (9-15)
        # and leaves comments and the cursor line without colour. Map it to
        # the normal colours, which read well on light and dark: the same
        # indices as the shells (theme.nix).
        luaConfigRC.ansi = ''
          local function ansi()
            for name, hl in pairs(vim.api.nvim_get_hl(0, {})) do
              local fg, bg = hl.ctermfg, hl.ctermbg
              if (fg and fg >= 9 and fg <= 14) or (bg and bg >= 9 and bg <= 14) then
                hl.ctermfg = (fg and fg >= 9 and fg <= 14) and fg - 8 or fg
                hl.ctermbg = (bg and bg >= 9 and bg <= 14) and bg - 8 or bg
                vim.api.nvim_set_hl(0, name, hl)
              end
            end
            local set = function(name, hl) vim.api.nvim_set_hl(0, name, hl) end
            set("Comment", { ctermfg = 8, italic = true })
            set("LineNr", { ctermfg = 8 })
            set("CursorLine", {})
            set("CursorLineNr", { bold = true })
            set("Visual", { reverse = true })
            set("Search", { ctermfg = 0, ctermbg = 3 })
            set("CurSearch", { ctermfg = 0, ctermbg = 3, bold = true })
            set("Pmenu", {})
            set("PmenuSel", { reverse = true })
            set("NonText", { ctermfg = 8 })
            set("WinSeparator", { ctermfg = 8 })
            set("SnacksIndent", { ctermfg = 8 })
            set("SnacksIndentScope", {})
            set("TreesitterContextBottom", { underline = true, sp = 8 })
            -- statusline: no reverse bar and no coloured blocks; the mode is
            -- bold text in its colour, the rest is quiet
            set("StatusLine", {})
            set("StatusLineNC", { ctermfg = 8 })
            set("MiniStatuslineModeNormal", { bold = true })
            set("MiniStatuslineModeInsert", { ctermfg = 4, bold = true })
            set("MiniStatuslineModeVisual", { ctermfg = 5, bold = true })
            set("MiniStatuslineModeReplace", { ctermfg = 1, bold = true })
            set("MiniStatuslineModeCommand", { ctermfg = 3, bold = true })
            set("MiniStatuslineModeOther", { ctermfg = 6, bold = true })
            set("MiniStatuslineDevinfo", { ctermfg = 8 })
            set("MiniStatuslineFilename", { link = "Normal" })
            set("MiniStatuslineFileinfo", { ctermfg = 8 })
            set("MiniStatuslineInactive", { ctermfg = 8 })
          end
          ansi()
          vim.api.nvim_create_autocmd("ColorScheme", { callback = ansi })

          -- no intro screen
          vim.opt.shortmess:append("I")

          -- Linux without a display (devil over SSH, Rex): the clipboard goes
          -- to the terminal on the client (OSC 52), and `gx` opens on the
          -- client through Rex. Paste reads nvim's own register: an OSC 52
          -- read waits for the terminal, and many terminals ask or refuse.
          -- Paste from the client clipboard with the terminal (cmd+v).
          if vim.fn.has("linux") == 1 and not os.getenv("DISPLAY") and not os.getenv("WAYLAND_DISPLAY") then
            local osc52 = require("vim.ui.clipboard.osc52")
            local function paste()
              return { vim.fn.split(vim.fn.getreg(""), "\n"), vim.fn.getregtype("") }
            end
            vim.g.clipboard = {
              name = "OSC 52",
              copy = { ["+"] = osc52.copy("+"), ["*"] = osc52.copy("*") },
              paste = { ["+"] = paste, ["*"] = paste },
            }
            if vim.fn.executable("rex") == 1 then
              vim.ui.open = function(path)
                return vim.system({ "rex", "open", path }), nil
              end
            end
          end
        '';

        autocmds = [
          # relative numbers and the cursor line only in the active window
          {
            event = [
              "WinEnter"
              "BufEnter"
              "FocusGained"
            ];
            callback = mkLuaInline ''
              function()
                if vim.wo.number then vim.wo.relativenumber = true end
                vim.wo.cursorline = true
              end
            '';
          }
          {
            event = [
              "WinLeave"
              "BufLeave"
              "FocusLost"
            ];
            callback = mkLuaInline ''
              function()
                if vim.wo.number then vim.wo.relativenumber = false end
                vim.wo.cursorline = false
              end
            '';
          }
          {
            # flash the yanked and the put text (0.13: hl_op handles both)
            event = [
              "TextYankPost"
              "TextPutPost"
            ];
            callback = mkLuaInline "function() vim.hl.hl_op({ timeout = 150 }) end";
          }
          # spell check only for prose
          {
            event = [ "FileType" ];
            pattern = [
              "markdown"
              "typst"
              "gitcommit"
            ];
            callback = mkLuaInline "function() vim.opt_local.spell = true end";
          }
        ];

        # languages: treesitter, LSP and format on save (conform)
        lsp = {
          enable = true;
          formatOnSave = true;
          # nvf's rust-analyzer root_dir runs `rustc --print sysroot` when
          # this is unset, and fails without rustc on PATH (no dev shell).
          # "discover" is rust-analyzer's own default.
          servers.rust-analyzer.settings.rust-analyzer.cargo.sysroot = "discover";
        };
        treesitter = {
          enable = true;
          # regex: the picker highlights search patterns with it
          grammars = [ pkgs.vimPlugins.nvim-treesitter.grammarPlugins.regex ];
          # the signature line of the function you are in, at the top
          context = {
            enable = true;
            setupOpts = {
              max_lines = 3;
              # nerd/unicode separator instead of the ascii dashes
              separator = "─";
            };
          };
        };
        languages = {
          enableTreesitter = true;
          enableFormat = true;
          nix = {
            enable = true;
            lsp.servers = [ "nil" ];
            format.type = [ "nixfmt" ];
          };
          markdown = {
            enable = true;
            # no marksman: it writes ~/.dotnet (languages.nix)
            lsp.enable = false;
            format.type = [ "prettier" ];
          };
          bash.enable = true;
          html = {
            enable = true;
            # loads at startup for every file type
            treesitter.autotagHtml = false;
          };
          css.enable = true;
          json.enable = true;
          typescript.enable = true;
          yaml.enable = true;
          toml.enable = true;
          typst.enable = true;
          lua.enable = true;
          just.enable = true;
          docker.enable = true;
          python = {
            enable = true;
            lsp.servers = [
              "ty"
              "ruff"
            ];
            format.type = [ "ruff" ];
          };
          rust.enable = true;
          nu.enable = true;
        };

        # picker, lazygit/lazydocker, notifications, indent guides, big files
        utility.snacks-nvim = {
          enable = true;
          setupOpts = {
            picker = {
              enabled = true;
              # frecency and history in SQLite (snacks loads it by path)
              db.sqlite3_path = "${lib.getLib pkgs.sqlite}/lib/libsqlite3${pkgs.stdenv.hostPlatform.extensions.sharedLibrary}";
            };
            notifier.enabled = true;
            bigfile.enabled = true;
            indent = {
              enabled = true;
              animate.enabled = false;
            };
          };
        };

        # a directory as a buffer: `-` opens the parent
        utility.oil-nvim.enable = true;

        utility.motion.flash-nvim.enable = true;
        utility.grug-far-nvim.enable = true;
        utility.undotree.enable = true;
        utility.direnv.enable = true;

        # no suggestions while typing: <C-Space> opens the menu
        autocomplete.blink-cmp = {
          enable = true;
          setupOpts.completion.ghost_text.enabled = false;
          setupOpts.completion.menu.auto_show = false;
          setupOpts.completion.menu.draw.columns = [
            [
              "kind_icon"
              "label"
              "label_description"
            ]
            [ "kind" ]
          ];
        };

        binds.whichKey = {
          enable = true;
          setupOpts.icons.mappings = true;
        };

        git.gitsigns.enable = true;

        # breadcrumbs in the winbar; click or pick to jump
        ui.dropbar-nvim = {
          enable = true;
          setupOpts.icons.enable = true;
        };

        mini = {
          ai.enable = true;
          surround.enable = true;
          pairs.enable = true;
          icons.enable = true;
          statusline = {
            enable = true;
            setupOpts = {
              use_icons = true;
              # the filename is path:line:col, copyable and jumpable with gF
              # (nvim itself takes `nvim +line path`); the location is
              # line/total. fileinfo (encoding, size) is dropped: crowded.
              content.active = mkLuaInline ''
                function()
                  local mode, mode_hl = MiniStatusline.section_mode({ trunc_width = 120 })
                  local git         = MiniStatusline.section_git({ trunc_width = 40 })
                  local diff        = MiniStatusline.section_diff({ trunc_width = 75 })
                  local diagnostic  = MiniStatusline.section_diagnostics({ trunc_width = 75 })
                  local lsp         = MiniStatusline.section_lsp({ trunc_width = 75 })
                  local name = vim.api.nvim_buf_get_name(0)
                  local pos = vim.api.nvim_win_get_cursor(0)
                  local total = vim.api.nvim_buf_line_count(0)
                  local filename = ("%s:%d:%d"):format(name, pos[1], pos[2] + 1)
                  local location = ("%d/%d"):format(pos[1], total)
                  return MiniStatusline.combine_groups({
                    { hl = mode_hl,                 strings = { mode } },
                    { hl = 'MiniStatuslineDevinfo', strings = { git, diff, diagnostic, lsp } },
                    '%<',
                    { hl = 'MiniStatuslineFilename', strings = { filename } },
                    '%=',
                    { hl = 'MiniStatuslineFileinfo', strings = { vim.bo.filetype, location } },
                  })
                end
              '';
            };
          };
        };

        # jk leaves insert mode
        lazy.plugins."better-escape.nvim" = {
          package = pkgs.vimPlugins.better-escape-nvim;
          setupModule = "better_escape";
          setupOpts = {
            default_mappings = false;
            mappings.i.j.k = "<Esc>";
          };
          event = [ "InsertEnter" ];
        };

        keymaps = [
          (key "n" "<leader>f" "function() Snacks.picker.files() end" "Find file")
          (key "n" "<leader>/" "function() Snacks.picker.grep() end" "Grep")
          (key "n" "<leader>b" "function() Snacks.picker.buffers() end" "Buffers")
          (key "n" "<leader>s" "function() Snacks.picker.lsp_symbols() end" "Symbols")
          (key "n" "<leader>x" "function() Snacks.picker.diagnostics() end" "Diagnostics")
          (key "n" "<leader>'" "function() Snacks.picker.resume() end" "Resume picker")
          (key "n" "<leader>g" "function() Snacks.lazygit() end" "lazygit")
          (key "n" "<leader>D" "function() Snacks.terminal('lazydocker') end" "lazydocker")
          (key "n" "<leader>r" "function() require('grug-far').open() end" "Search and replace")
          (key "n" "<leader>u" "function() vim.cmd.UndotreeToggle() end" "Undo tree")
          (key "n" "<leader>;" "function() require('dropbar.api').pick() end" "Pick in breadcrumbs")
          (key "n" "-" "function() vim.cmd.Oil() end" "Parent directory")
        ];
      };
    };
in
{
  perSystem =
    { pkgs, ... }:
    {
      packages.nvim =
        (inputs.nvf.lib.neovimConfiguration {
          inherit pkgs;
          modules = [ nvim ];
        }).neovim;
    };

  flake.modules.homeManager.default =
    { pkgs, ... }:
    {
      home.packages = [ inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.nvim ];
      home.sessionVariables.EDITOR = "nvim";
    };
}
