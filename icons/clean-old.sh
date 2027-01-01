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
      [ -e "$here/$group/$size/$n" ] || rm -f "$theme/$group/$size/$n"
    done
  done
done
exit 0
