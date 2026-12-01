{
  flake.modules.homeManager.default = {
    # bat everywhere: as cat, as the man pager, as the general pager.
    # MANROFFOPT=-c: groff emits overstrike instead of SGR -- col strips
    # overstrikes cleanly but eats the "\x1b[" of SGR sequences, which
    # used to leak literal fragments (1m, 0m, 4m) into the pager input.
    # PAGER is bat --plain: piped text (tldr, git without delta, ...) gets
    # no header, no grid, no "STDIN" title. bat pages through less -RF,
    # and -F quits at once when the text fits the screen.
    home.sessionVariables = {
      MANROFFOPT = "-c";
      MANPAGER = "sh -c 'col -bx | bat -l man -p'";
      PAGER = "bat --plain";
    };

    programs.bat = {
      enable = true;
      config = {
        paging = "auto";
        pager = "less -RF";
      };
    };

    programs.nushell.shellAliases.cat = "bat --paging=auto";
  };
}
