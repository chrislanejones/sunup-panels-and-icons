#!/bin/sh
# Used by the installers. Removes KDE icons that an older Ember version put in
# the installed theme and that now have an Ember drawing. Touches nothing else.
theme=$1
here=$(dirname "$0")/Ember-Icons
[ -d "$theme" ] || exit 0
for size in 16 22 24 32; do
  for group in actions apps devices places preferences status; do
    [ -d "$theme/$group/$size" ] || continue
    for f in "$here/system/$size"/*.svg; do
      n=${f##*/}
      [ -f "$theme/$group/$size/$n" ] && [ ! -e "$here/$group/$size/$n" ] && rm -f "$theme/$group/$size/$n"
    done
  done
done
# the same for icons that are now colored tiles
tmp=$(mktemp) && ls "$here/48x48/apps" | sed 's/\.png$//' > "$tmp"
(cd "$theme" && find actions apps applets devices preferences status system -name '*.svg' 2>/dev/null) |
  awk -v names="$tmp" 'BEGIN { while ((getline n < names) > 0) tile[n] = 1 } { b = $0; sub(".*/", "", b); sub(/\.svg$/, "", b); if (b in tile) print }' |
  while IFS= read -r f; do [ -e "$here/$f" ] || [ -L "$here/$f" ] || rm -f "$theme/$f"; done
rm -f "$tmp"
exit 0
