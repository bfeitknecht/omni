{
  flake.modules.homeManager.ghostty =
    { pkgs, ... }:
    {
      programs.ghostty = {
        enable = true;
        # the app comes from the homebrew cask; HM manages only the config
        package = null;

        settings = {
          # the cask updates Ghostty, not Ghostty itself
          auto-update = "off";

          theme = "light:Builtin Light,dark:Builtin Dark";
          font-family = "CommitMono Nerd Font";
          # gamma-correct blending: anti-aliased text without the thin, light
          # edges of the native blending (dark text on light most of all)
          alpha-blending = "linear-corrected";

          macos-titlebar-style = "hidden";
          resize-overlay = "never";
          window-padding-x = 10;
          window-padding-y = 8;
          window-padding-balance = true;

          unfocused-split-opacity = 0.5;

          # A steady block cursor, also at the prompt (no-cursor: the shell
          # integration does not change it to a bar)
          cursor-style = "block";
          cursor-style-blink = false;
          mouse-hide-while-typing = true;

          copy-on-select = "clipboard";

          # ssh: install xterm-ghostty's terminfo on the remote host when it
          # has none, else fall back to TERM=xterm-256color
          shell-integration-features = "no-cursor,ssh-terminfo,ssh-env";
        };
      };

      # CoreText ignores profile symlinks. Copy only the base family to
      # the user font directory to avoid duplicate variants in the picker.
      home.packages = [
        (pkgs.runCommand "commit-mono-nerd-font" { } ''
          mkdir -p $out/share/fonts/opentype/NerdFonts/CommitMono
          cp ${pkgs.nerd-fonts.commit-mono}/share/fonts/opentype/NerdFonts/CommitMono/CommitMonoNerdFont-*.otf \
            $out/share/fonts/opentype/NerdFonts/CommitMono/
        '')
      ];
    };
}
