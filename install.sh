#!/bin/sh
# Install the Ghostty per-directory theming into ~/.ghostty (or $GHOSTTY_THEME_HOME).
#
#   ./install.sh
#
# Safe to re-run. Scripts are replaced (a changed one is kept as *.bak first);
# the two .conf mappings are created from *.example.conf only when missing,
# so your own entries survive an upgrade. Then ghostty-cwd-theme is linked
# into ~/.local/bin and ~/.zshrc gets one line sourcing claude-theme.zsh,
# unless it already has it.

set -eu

src=$(cd "$(dirname "$0")" && pwd)
dest=${GHOSTTY_THEME_HOME:-$HOME/.ghostty}
bin=$HOME/.local/bin
zshrc=${ZDOTDIR:-$HOME}/.zshrc

scripts="claude-theme.zsh theme-lib.zsh reset-theme.zsh ghostty-cwd-theme"
confs="dir-themes claude-themes"

mkdir -p "$dest/themes" "$bin"

for f in $scripts; do
  if [ -f "$dest/$f" ] && ! cmp -s "$src/$f" "$dest/$f"; then
    cp -p "$dest/$f" "$dest/$f.bak"
    echo "backed up $dest/$f -> $f.bak"
  fi
  cp "$src/$f" "$dest/$f"
done
chmod 755 "$dest/ghostty-cwd-theme" "$dest/reset-theme.zsh"
chmod 644 "$dest/claude-theme.zsh" "$dest/theme-lib.zsh"

for f in $confs; do
  if [ -e "$dest/$f.conf" ]; then
    echo "kept existing $dest/$f.conf"
  else
    cp "$src/$f.example.conf" "$dest/$f.conf"
    chmod 644 "$dest/$f.conf"
  fi
done

# The script resolves theme-lib.zsh through the symlink, so a link is enough.
ln -sf "$dest/ghostty-cwd-theme" "$bin/ghostty-cwd-theme"

# The rc may spell the path with ~ or $HOME, so check all three forms.
rel=${dest#"$HOME"}
[ "$rel" != "$dest" ] && shown="~$rel" || shown=$dest
line="[[ -r $shown/claude-theme.zsh ]] && source $shown/claude-theme.zsh"
if [ -f "$zshrc" ] && grep -qF -e "$dest/claude-theme.zsh" \
     -e "~$rel/claude-theme.zsh" -e "\$HOME$rel/claude-theme.zsh" "$zshrc"; then
  echo "$zshrc already sources claude-theme.zsh"
else
  printf '\n%s\n' "$line" >> "$zshrc"
  echo "added to $zshrc: $line"
fi

case ":$PATH:" in
  *":$bin:"*) ;;
  *) echo "warning: $bin is not on PATH; ghostty-cwd-theme won't be found until it is" ;;
esac

[ -d /Applications/Ghostty.app ] ||
  echo "warning: /Applications/Ghostty.app not found; only themes in $dest/themes/ will resolve"

echo "installed to $dest — open a new Ghostty tab or run: source $zshrc"
