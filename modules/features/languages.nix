{
  # Zed uses these tools outside project shells. Neovim supplies its own.
  flake.modules.homeManager.default =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        nodejs
        prettier
        bash-language-server
        shellcheck
        shfmt
        vscode-langservers-extracted
        typescript-language-server
        typescript
        yaml-language-server
        taplo
        typst
        tinymist
        lua-language-server
        just-lsp
        dockerfile-language-server
      ];
    };
}
