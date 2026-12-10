# ── Shared Ghostty theme lookup and painting ─────────────────────────────────
# Sourced by claude-theme.zsh (which owns the cd hook and the claude() wrapper)
# and by ghostty-cwd-theme (which edits dir-themes.conf). Defining a function
# here has no side effects: nothing is installed, nothing is painted until a
# caller asks. Verified against Ghostty 1.3.1.
#
# A theme's colours are pushed into the live pane with OSC escapes (4 = palette
# entry, 10/11/12 = fg/bg/cursor), so no colour is hardcoded and Ghostty's own
# config file is never touched. reset-theme.zsh undoes it.
#
# The two mappings are re-read on every lookup, so edits to them take effect
# with no re-source:
#
#   dir-themes.conf     theme per directory
#   claude-themes.conf  overrides for Claude Code sessions

_GHOSTTY_THEME_DIR=${${(%):-%x}:A:h}
_GHOSTTY_APP_THEMES=/Applications/Ghostty.app/Contents/Resources/ghostty/themes

_ghostty_theme_from() {          # <conf> <dir> -> theme name, empty if no match
  setopt localoptions extendedglob
  local conf=$1 dir=${2:A} line key val best= theme= fallback=
  [[ -r $conf ]] || return 1
  while IFS= read -r line; do
    [[ $line == [[:space:]]#(\#*|) ]] && continue        # comment or blank
    key=${${${line%%=*}##[[:space:]]##}%%[[:space:]]##}
    val=${${${line#*=}##[[:space:]]##}%%[[:space:]]##}
    [[ $key == default ]] && { fallback=$val; continue }
    key=${key/#\~/$HOME}
    [[ $dir == $key || $dir == $key/* ]] || continue
    (( $#key > $#best )) && { best=$key; theme=$val }    # longest prefix wins
  done < $conf
  print -r -- ${theme:-$fallback}
}

_ghostty_theme_for_dir() {       # the theme a plain shell uses in <dir>
  _ghostty_theme_from $_GHOSTTY_THEME_DIR/dir-themes.conf $1
}

_ghostty_theme_for_claude() {    # ... and the one a Claude session uses there
  local override=$(_ghostty_theme_from $_GHOSTTY_THEME_DIR/claude-themes.conf $1)
  [[ -n $override ]] && { print -r -- $override; return }
  _ghostty_theme_for_dir $1
}

_ghostty_theme_file() {          # <theme name> -> readable file, or failure
  # Your own themes in ~/.ghostty/themes/ win over the ones Ghostty ships.
  local file
  for file in $_GHOSTTY_THEME_DIR/themes/$1 $_GHOSTTY_APP_THEMES/$1; do
    [[ -r $file ]] && { print -r -- $file; return }
  done
  return 1
}

_ghostty_theme_apply() {         # <theme name> -> colours pushed into the pane
  local name=$1 file line key val out=
  file=$(_ghostty_theme_file $name) || return 1
  while IFS= read -r line; do
    key=${${line%%=*}// /}   # "palette = 0=#1d202f" -> key "palette"
    val=${${line#*=}// /}    #                       -> val "0=#1d202f"
    case $key in
      palette)      out+="\033]4;${val%%=*};${val#*=}\a" ;;
      foreground)   out+="\033]10;$val\a" ;;
      background)   out+="\033]11;$val\a" ;;
      cursor-color) out+="\033]12;$val\a" ;;
    esac
  done < $file
  printf '%b' "$out" > /dev/tty
  _GHOSTTY_THEME_CURRENT=$name
}

_ghostty_theme_reset() {
  # reset-theme.zsh is a bare printf, so source rather than fork; it stays the
  # single definition of the reset sequence and is runnable by hand.
  source $_GHOSTTY_THEME_DIR/reset-theme.zsh
  _GHOSTTY_THEME_CURRENT=
}
