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
right_format = "($shlvl)( $status)( \\($git_branch( $git_state)($git_status)\\))( ${custom.time})"

[git_branch]
format = "$branch"

[git_state]
format = "$state( $progress_current/$progress_total)"
rebase = "REBASE"
merge = "MERGE"
revert = "REVERT"
cherry_pick = "CHERRY"
bisect = "BISECT"
am = "AM"
am_or_rebase = "AM/REBASE"

[git_status]
format = "( $all_status)( $ahead_behind)"
up_to_date = "="
ahead = ">${count}"
behind = "<${count}"
diverged = ">${ahead_count}<${behind_count}"
conflicted = "!${count}"
stashed = "\\$${count}"
deleted = "-${count}"
renamed = "~${count}"
modified = "*${count}"
staged = "+${count}"
untracked = "%${count}"
```
