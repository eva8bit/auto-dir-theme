#!/bin/zsh
# Hand the Ghostty pane back to whatever Ghostty's own config says: OSC 104
# resets the 256-colour palette, 110/111/112 the foreground, background and
# cursor. Nothing is restored from a saved copy — the terminal re-reads its
# configured values — so this is correct even after you change config.ghostty.
#
# Run it directly if a session ever dies without cleaning up and leaves a pane
# tinted. claude-theme.zsh sources it, so the sequence lives in one place only;
# the two files belong together.
#
# Written to /dev/tty rather than stdout so it still reaches the terminal when
# the script's output is piped or redirected.
printf '\033]104\a\033]110\a\033]111\a\033]112\a' > /dev/tty
