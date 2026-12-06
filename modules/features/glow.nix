{
  # glow: Markdown in the terminal, paged. Its own style in the 16 ANSI
  # colours (theme.nix): glow's built-in styles use 256 colours and guess the
  # background, which goes wrong through Rex and in light mode.
  flake.modules.homeManager.default =
    { lib, pkgs, ... }:
    let
      bold = color: {
        inherit color;
        bold = true;
      };
      style = {
        document = {
          block_prefix = "\n";
          block_suffix = "\n";
          margin = 2;
        };
        block_quote = {
          indent = 1;
          indent_token = "│ ";
          color = "8";
        };
        paragraph = { };
        list.level_indent = 2;
        heading = {
          block_suffix = "\n";
          bold = true;
        };
        h1 = {
          prefix = "# ";
          color = "4";
          underline = true;
        };
        h2 = {
          prefix = "## ";
          color = "4";
        };
        h3.prefix = "### ";
        h4.prefix = "#### ";
        h5.prefix = "##### ";
        h6 = {
          prefix = "###### ";
          color = "8";
        };
        text = { };
        strikethrough.crossed_out = true;
        emph.italic = true;
        strong.bold = true;
        hr = {
          color = "8";
          format = "\n────────\n";
        };
        item.block_prefix = "• ";
        enumeration.block_prefix = ". ";
        task = {
          ticked = "[x] ";
          unticked = "[ ] ";
        };
        link = {
          color = "4";
          underline = true;
        };
        link_text = bold "4";
        image = {
          color = "5";
          underline = true;
        };
        image_text = {
          color = "8";
          format = "Image: {{.text}} →";
        };
        code.color = "3";
        # plain text: chroma (the highlighter) knows no ANSI indices
        code_block.margin = 2;
        table = { };
        definition_description.block_prefix = "\n→ ";
      };
      # the config in the store: glow finds it through GLOW_CONFIG_HOME
      configDir = pkgs.writeTextDir "glow.yml" (
        builtins.toJSON {
          style = toString (pkgs.writeText "glow-ansi.json" (builtins.toJSON style));
          pager = true;
          width = 100;
          mouse = false;
        }
      );
    in
    {
      # glow pages through less: the general PAGER (bat.nix) would treat
      # glow's output as text to highlight
      home.packages = [
        (pkgs.symlinkJoin {
          name = "glow";
          paths = [ pkgs.glow ];
          nativeBuildInputs = [ pkgs.makeWrapper ];
          postBuild = ''
            wrapProgram $out/bin/glow \
              --set GLOW_CONFIG_HOME ${configDir} \
              --set PAGER "${lib.getExe pkgs.less} -RF"
          '';
        })
      ];
    };
}
