# ── Ghostty colours that follow the directory, and Claude Code sessions ──────
# Sourced from ~/.zshrc. Ghostty can't theme a directory or a child process on
# its own, so it's driven from the shell: theme-lib.zsh beside this file does
# the lookups and pushes colours into the live pane, and this file decides
# when — on cd, and around a claude run.
#
# Two mappings, both beside this file and both re-read on every lookup, so
# edits take effect with no re-source:
#
#   dir-themes.conf     theme per directory, applied to the shell on cd
#   claude-themes.conf  overrides for Claude Code sessions; empty means a
#                       session just keeps the theme of its directory
#
# `ghostty-cwd-theme` (beside this file, symlinked into ~/.local/bin) edits
# dir-themes.conf for the current directory and repaints the pane.

_GHOSTTY_THEME_DIR=${${(%):-%x}:A:h}

# Without the library there is nothing to theme with; leave the shell alone
# rather than break every prompt with errors.
if [[ ! -r $_GHOSTTY_THEME_DIR/theme-lib.zsh ]]; then
  print -u2 "claude-theme.zsh: theme-lib.zsh is missing, Ghostty theming is off"
  return 0
fi
source $_GHOSTTY_THEME_DIR/theme-lib.zsh

_GHOSTTY_THEME_CURRENT=          # empty = pane is on Ghostty's own colours

_ghostty_theme_chpwd() {
  # Only a real interactive Ghostty pane, and never from a shell inside a
  # Claude session — those would repaint the pane the session owns.
  [[ -o interactive && $TERM_PROGRAM == ghostty && -t 1 && -z $CLAUDE_GHOSTTY_THEMED ]] || return
  local theme=$(_ghostty_theme_for_dir $PWD)
  [[ $theme == $_GHOSTTY_THEME_CURRENT ]] && return    # already there, stay quiet
  if [[ -n $theme ]]; then
    _ghostty_theme_apply $theme
  else
    _ghostty_theme_reset                               # directory has no theme
  fi
}

autoload -Uz add-zsh-hook
add-zsh-hook chpwd _ghostty_theme_chpwd
_ghostty_theme_chpwd             # and once for the directory the shell opens in

ghostty-cwd-theme() {
  # The command repaints the pane itself, but it's a child process and can't
  # touch _GHOSTTY_THEME_CURRENT here. Left stale, a later cd into a directory
  # whose theme happens to match the old name would skip a repaint the pane
  # actually needs, so re-read the cache from the conf it just edited.
  local rc=0
  command ghostty-cwd-theme "$@" || rc=$?
  if (( rc == 0 )) && [[ $TERM_PROGRAM == ghostty && -z $CLAUDE_GHOSTTY_THEMED ]]; then
    _GHOSTTY_THEME_CURRENT=$(_ghostty_theme_for_dir $PWD)
  fi
  return $rc
}

claude() {
  # Plain passthrough when there's no Ghostty pane to recolour (piped output, a
  # different terminal) or when an outer claude already owns the colours — the
  # latter stops a `claude` run from inside a Bash tool call repainting the
  # pane out from under the session driving it.
  if [[ $TERM_PROGRAM != ghostty || ! -t 1 || -n $CLAUDE_GHOSTTY_THEMED ]]; then
    command claude "$@"
    return
  fi

  local -x CLAUDE_GHOSTTY_THEMED=1
  local rc=0 back=$(_ghostty_theme_for_dir $PWD)
  _ghostty_theme_apply "$(_ghostty_theme_for_claude $PWD)"
  {
    command claude "$@" || rc=$?
  } always {
    # Back to the directory's own theme on every exit path, Ctrl-C included;
    # a hard reset only if this directory has no theme, so the pane can never
    # be left holding a session's colours.
    if [[ -n $back ]]; then
      _ghostty_theme_apply $back
    else
      _ghostty_theme_reset
    fi
  }
  return $rc
}
