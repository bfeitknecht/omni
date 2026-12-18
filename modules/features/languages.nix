{
  # The language servers and formatters for every project, also without a
  # dev shell, on PATH. Zed takes them from there before it downloads its
  # own: those are prebuilt and do not start on NixOS (devil), and Node.js
  # here is the one Zed's npm-based servers and prettier run on. nvim carries
  # its own (nvim.nix). A repo's flake can pin other versions; its
  # .zed/settings.json picks its formatter.
  flake.modules.homeManager.default =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        nodejs
        prettier
        # markdown: no language server. marksman (.NET) writes ~/.dotnet
        # and has no setting to move it; prettier formats markdown.
        # shell
        bash-language-server
        shellcheck
        shfmt
        # HTML, CSS, JSON
        vscode-langservers-extracted
        # JS, TS
        typescript-language-server
        typescript
        yaml-language-server
        # TOML
        taplo
        typst
        tinymist
        lua-language-server
        just-lsp
        dockerfile-language-server
      ];
    };
}
