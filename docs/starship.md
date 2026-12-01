# Starship prompt

Specification from the former README.

configured through HM. these settings apply to zsh and nushell.

shell

```
$USER@$HOSTNAME:$PWD        #(x$SHLVL) [ERR] GIT NOW
SYM
```

Zed or Rex (compact)

```
SYM     #(x$SHLVL) [ERR] GIT
```

GIT

```
[git_status]
up_to_date = "="
ahead = ">${count}"
behind = "<${count}"
diverged = ">${ahead_count}<${behind_count}"
untracked = "%${count}"
stashed = "\\$${count}"
conflicted = "!${count}"
modified = "*${count}"
staged = "+${count}"
deleted = "-${count}"
renamed = "~${count}"


[git_state]
rebase = "REBASE"
merge = "MERGE"
revert = "REVERT"
cherry_pick = "CHERRY"
bisect = "BISECT"
am = "AM"
am_or_rebase = "AM/REBASE"
```

