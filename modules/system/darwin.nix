{ config, ... }:
let
  inherit (config) username;
in
{
  flake.modules.darwin.default = {
    # the lix installer owns the daemon and /etc/nix/nix.conf
    nix.enable = false;
    # nix-darwin owns the shell files in /etc (zshrc, zshenv, zprofile,
    # bashrc): its environment puts nix on PATH, so Lix's lines there are not
    # needed. install.sh keeps the originals as <file>.before-nix-darwin.

    # the darwin home fact, once -- HM derives home.homeDirectory from it
    users.users.${username}.home = "/Users/${username}";
    system = {
      primaryUser = username;
      stateVersion = 7;
    };

    # zimfw's completion module owns compinit -- the global one would
    # populate _comps first (zim warning); promptInit stays out of the
    # way (starship owns the prompt)
    programs.zsh = {
      enableCompletion = false;
      promptInit = "";
    };
  };
}
