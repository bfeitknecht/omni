{
  flake.modules.homeManager.default =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.any-nix-shell ];

      # any-nix-shell's prompt hook stays off (it re-sets RPROMPT, clobbering
      # starship); the wrappers stay: nix shell/nix-shell/run/develop drop into zsh
      programs.zsh.initContent = ''
        nix-shell() { ${pkgs.any-nix-shell}/bin/.any-nix-shell-wrapper zsh "$@"; }
        nix() {
          if [[ "$1" == "run" || "$1" == "develop" || "$1" == "shell" ]]; then
            ${pkgs.any-nix-shell}/bin/.any-nix-wrapper zsh "$@"
          else
            command nix "$@"
          fi
        }
      '';

      # nom execs the real nix and never sees these defs; there SHELL applies (zsh.nix)
      programs.nushell.extraConfig = ''
        def --wrapped nix-shell [...args: string] {
          ^${pkgs.any-nix-shell}/bin/.any-nix-shell-wrapper zsh ...$args
        }
        def --wrapped nix [...args: string] {
          let sub = ($args | get 0? | default "")
          let passthrough = ($args | any {|a| $a in ["-c" "--command" "--run"] })
          if (not $passthrough) and ($sub == "shell" or $sub == "develop" or $sub == "run") {
            ^${pkgs.any-nix-shell}/bin/.any-nix-wrapper zsh ...$args
          } else {
            ^nix ...$args
          }
        }
      '';
    };
}
