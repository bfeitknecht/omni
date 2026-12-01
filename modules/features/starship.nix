# the prompt; specification: docs/starship.md
{
  flake.modules.homeManager.default =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      programs.starship =
        let
          # starship interpolates ${count}-style variables in format strings;
          # built by concatenation so nix ${ interpolation stays out of the way
          count = "$" + "{count}";
          ahead = "$" + "{ahead_count}";
          behind = "$" + "{behind_count}";
          # compact in Zed and Rex (Rex blocks set REX_BLOCK)
          fullPrompt = ''[[ -z "$ZED_TERM" && -z "$REX_BLOCK" && "$TERM" != *rex* ]]'';
          shell = [
            (lib.getExe pkgs.zsh)
            "-f"
          ];
        in
        {
          enable = true;
          configPath = "${config.xdg.configHome}/starship/starship.toml";
          settings = {
            add_newline = false;
            format = "(\${custom.prompt} )$character";
            right_format =
              ''($shlvl)( $status)( \($git_branch( $git_state)($git_status)\))'' + "( \${custom.time})";

            character = {
              success_symbol = "%";
              error_symbol = "X";
            };
            shlvl = {
              disabled = false;
              format = "$symbol";
              symbol = "#";
              repeat = true;
              threshold = 1;
            };
            status = {
              # off by default in starship: without this [ERR] never shows
              disabled = false;
              # the one colour in the prompt: bold red on error (ANSI red)
              format = ''\[$status\]($style)'';
              style = "bold red";
            };
            git_branch.format = "$branch";
            git_state = {
              format = "$state( $progress_current/$progress_total)";
              rebase = "REBASE";
              merge = "MERGE";
              revert = "REVERT";
              cherry_pick = "CHERRY";
              bisect = "BISECT";
              am = "AM";
              am_or_rebase = "AM/REBASE";
            };
            git_status = {
              format = "( $all_status)( $ahead_behind)";
              up_to_date = "=";
              # ahead and behind know only ${count}; ${ahead_count} and
              # ${behind_count} exist in diverged alone (behind showed a bare <)
              ahead = ">" + count;
              behind = "<" + count;
              diverged = ">" + ahead + "<" + behind;
              untracked = "%" + count;
              # a literal $ must be escaped (\$) in a starship format string;
              # "$${count}" failed to parse and hid the stash count
              stashed = "\\$" + count;
              conflicted = "!" + count;
              modified = "*" + count;
              staged = "+" + count;
              deleted = "-" + count;
              renamed = "~" + count;
            };
            custom.prompt = {
              description = "The left prompt (conditional)";
              format = "$output";
              when = fullPrompt;
              command = ''printf '%s@%s:%s' "$USER" "$HOST" '' + "\"\${PWD/#$HOME/~}\""; # holy abomination
              inherit shell;
            };
            custom.time = {
              format = "$output";
              description = "The current time (conditional)";
              when = fullPrompt;
              # command = "date +'%Y-%m-%dT%H:%M:%S%z'";
              command = "date -Iseconds";
              inherit shell;
            };
          };
          enableZshIntegration = true;
          enableNushellIntegration = false;
        };

      xdg.configFile."starship/root.toml".source = (pkgs.formats.toml { }).generate "starship-root.toml" (
        lib.recursiveUpdate config.programs.starship.settings { character.success_symbol = "#"; }
      );

      programs.zsh.initContent = ''
        # no space after the right prompt (zsh keeps one column free by default)
        ZLE_RPROMPT_INDENT=0

        # root (sudo -s keeps this zshrc): the same prompt, with # as the
        # symbol. starship's character module knows no uid.
        (( EUID == 0 )) && export STARSHIP_CONFIG="${config.xdg.configHome}/starship/root.toml"
      '';

      programs.nushell = {
        extraEnv = ''
          $env.STARSHIP_CONFIG = ($nu.default-config-dir | path dirname | path join "starship" "starship.toml")
        '';
        extraConfig = ''
          $env.STARSHIP_SHELL = "nu"
          $env.config.render_right_prompt_on_last_line = false

          # Monochrome prompt, red on error only: nushell's own prompt colours
          # (reedline paints green/cyan) are cancelled by a reset per prompt string.
          let reset = (ansi reset)

          $env.PROMPT_COMMAND = { ||
            # compact in Zed and Rex (Rex blocks set REX_BLOCK)
            if ('ZED_TERM' in $env or 'REX_BLOCK' in $env or ($env.TERM? | default "" | str contains "rex")) {
              $reset
            } else {
              $reset ++ (^${lib.getExe config.programs.starship.package} module custom.prompt) ++ "\n"
            }
          }
          $env.PROMPT_COMMAND_RIGHT = { ||
            $reset ++ (^${lib.getExe config.programs.starship.package} prompt --right $"--status=($env.LAST_EXIT_CODE)")
          }

          $env.PROMPT_INDICATOR = $reset
          $env.PROMPT_INDICATOR_VI_NORMAL = $"($reset)$ "
          $env.PROMPT_INDICATOR_VI_INSERT = $"($reset): "
          $env.PROMPT_MULTILINE_INDICATOR = $"($reset)... "

          $env.TRANSIENT_PROMPT_COMMAND = { || $reset }
          $env.TRANSIENT_PROMPT_COMMAND_RIGHT = { || $reset }
          $env.TRANSIENT_PROMPT_INDICATOR = $"($reset)$"
          $env.TRANSIENT_PROMPT_MULTILINE_INDICATOR = $"($reset)    "
        '';
      };
    };
}
