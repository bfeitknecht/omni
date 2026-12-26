{
  flake.modules.homeManager.default =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      programs.direnv = {
        enable = true;
        nix-direnv.enable = true;
        nix-direnv.package = pkgs.lixPackageSets.stable.nix-direnv;
        # HM's nushell hook redirects to /dev/stderr; when stderr is a pipe
        # (Zed's remote terminal) nushell cannot open it. Own hook below.
        enableNushellIntegration = false;
      };

      # HM's direnv hook, with direnv's messages captured and printed instead
      programs.nushell.extraConfig = lib.mkAfter ''
        $env.config = ($env.config? | default {})
        $env.config.hooks = ($env.config.hooks? | default {})
        $env.config.hooks.pre_prompt = (
            $env.config.hooks.pre_prompt?
            | default []
            | append {||
                let result = (^${lib.getExe config.programs.direnv.package} export json | complete)
                if ($result.stderr | is-not-empty) {
                    print --stderr --no-newline $result.stderr
                }
                let direnv = ($result.stdout | from json --strict | default {})

                for key in ($direnv | columns) {
                    if ($direnv | get $key) == null {
                        hide-env --ignore-errors $key
                    }
                }

                $direnv
                | items {|key, value|
                    let value = do (
                        {
                          "PATH": {
                            from_string: {|s| $s | split row (char esep) | path expand --no-symlink }
                            to_string: {|v| $v | path expand --no-symlink | str join (char esep) }
                          }
                        }
                        | merge ($env.ENV_CONVERSIONS? | default {})
                        | get ([[value, optional, insensitive]; [$key, true, true] [from_string, true, false]] | into cell-path)
                        | if ($in | is-empty) { {|x| $x} } else { $in }
                    ) $value
                    return [ $key $value ]
                }
                | where {|pair| $pair.1 != null }
                | into record
                | load-env
            }
        )
      '';
    };
}
