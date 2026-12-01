{
  flake.modules.homeManager.default =
    { config, lib, ... }:
    {
      # Completions for 1000+ CLIs in zsh and nushell
      programs.carapace = {
        enable = true;
        enableZshIntegration = false;
        enableNushellIntegration = true;
      };

      # zsh by hand: it must load after zimfw's compinit (zsh.nix, order 960)
      programs.zsh.initContent = lib.mkOrder 970 ''
        source <(${lib.getExe config.programs.carapace.package} _carapace zsh)
      '';
    };
}
