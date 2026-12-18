{
  # Tools that put a directory in ~ by default, moved to the XDG base
  # directories. Only what each tool supports itself (an env var or a
  # setting); no wrappers. What stays in ~ and why: docs/anti.md (XDG).
  flake.modules.homeManager.default =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (config.xdg) configHome cacheHome dataHome;
    in
    {
      # Rex: xterm-rex comes from the profiles in TERMINFO_DIRS on NixOS
      # (home.packages and the system). macOS keeps ~/.terminfo: its ncurses
      # also needs the hashed layout that only the module writes.
      programs.rex.terminfo = lib.mkIf pkgs.stdenv.hostPlatform.isLinux false;

      home.sessionVariables = {
        # cargo: the registry cache and installed binaries (~/.cargo)
        CARGO_HOME = "${dataHome}/cargo";
        # kubectl: the discovery and http cache (~/.kube/cache) and the
        # default kubeconfig (~/.kube/config). infra passes its own
        # --kubeconfig, so this one is only the fallback.
        KUBECONFIG = "${configHome}/kube/config";
        KUBECACHEDIR = "${cacheHome}/kube";
        # npm: the package cache (~/.npm) and the user npmrc (~/.npmrc)
        NPM_CONFIG_CACHE = "${cacheHome}/npm";
        NPM_CONFIG_USERCONFIG = "${configHome}/npm/npmrc";
        # Claude Code (Zed's agent): config, sessions, .claude.json (~/.claude)
        CLAUDE_CONFIG_DIR = "${configHome}/claude";
        # Mistral Vibe: config, sessions and logs (~/.vibe)
        VIBE_HOME = "${configHome}/vibe";
      };

      # nix: per-user links (~/.nix-profile, ~/.nix-defexpr) go to ~/.local/state/nix,
      # set by the system nix.conf (linux.nix). A home nix.conf must not set it: bf is
      # not a trusted user, the daemon warned on every command. Standalone homes only.
      nix.settings.use-xdg-base-directories = lib.mkIf (
        pkgs.stdenv.hostPlatform.isLinux && !config.submoduleSupport.enable
      ) (lib.mkDefault true);
    };
}
