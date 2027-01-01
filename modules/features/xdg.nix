{
  # Use native XDG settings. See docs/anti.md for exceptions.
  flake.modules.homeManager.default =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (config.xdg) configHome cacheHome dataHome;
      variables = {
        CARGO_HOME = "${dataHome}/cargo";
        GOPATH = "${dataHome}/go";
        KUBECONFIG = "${configHome}/kube/config";
        KUBECACHEDIR = "${cacheHome}/kube";
        NPM_CONFIG_CACHE = "${cacheHome}/npm";
        NPM_CONFIG_USERCONFIG = "${configHome}/npm/npmrc";
        CLAUDE_CONFIG_DIR = "${configHome}/claude";
        VIBE_HOME = "${configHome}/vibe";
      };
    in
    {
      programs.rex.terminfo = lib.mkIf pkgs.stdenv.hostPlatform.isLinux false;

      home.sessionVariables = variables;
      # User services, such as OpenCode, start outside the login shell.
      systemd.user.sessionVariables = lib.mkIf pkgs.stdenv.hostPlatform.isLinux variables;

      # NixOS sets this in the system config for embedded homes.
      nix.settings.use-xdg-base-directories = lib.mkIf (
        pkgs.stdenv.hostPlatform.isLinux && !config.submoduleSupport.enable
      ) (lib.mkDefault true);
    };
}
