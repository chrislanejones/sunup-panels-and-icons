#!/bin/bash
# Gives Ember colors and icons to apps that run as administrator,
# such as Btrfs Assistant. This is the only script here that needs sudo.
#   sudo ./admin-apps.sh           dark
#   sudo ./admin-apps.sh --light   light
#   sudo ./admin-apps.sh --undo    back to how it was
# It only touches the administrator's own look: /root/.config/kdeglobals
# and the Ember icons in /root/.local/share/icons
set -u
cd "$(dirname "$(readlink -f "$0")")" || exit 1
[ "$(id -u)" -eq 0 ] || { echo "Run this one with sudo: sudo ./admin-apps.sh"; exit 1; }
g=/root/.config/kdeglobals; b=/root/.config/kdeglobals.before-ember
case "${1:-}" in
  --undo)
    if [ -e "$b" ]; then mv "$b" "$g"; echo "Restored the administrator's old look."
    elif head -1 "$g" 2>/dev/null | grep -q '^# Ember'; then mv "$g" "$g.ember-off"; echo "Turned Ember off for administrator apps."
    else echo "Ember is not on for administrator apps. Nothing was changed."; fi
    exit 0 ;;
  ""|--dark) s=EmberDark; i=Ember-Icons-Dark ;; --light) s=EmberLight; i=Ember-Icons ;;
  *) echo "Unknown option: $1"; exit 1 ;;
esac
[ -r "color-schemes/$s.colors" ] && [ -d icons/$i ] || { echo "Run this from inside the Ember-KDE folder."; exit 1; }
mkdir -p /root/.config /root/.local/share/icons
if [ -e "$g" ] && [ ! -e "$b" ] && ! head -1 "$g" | grep -q '^# Ember'; then cp -p "$g" "$b"; fi
{ echo "# Ember"; cat "color-schemes/$s.colors"; printf '\n[Icons]\nTheme=%s\n\n[KDE]\nwidgetStyle=Breeze\n' $i; } > "$g"
sh icons/clean-old.sh /root/.local/share/icons/Ember-Icons
cp -rPT --remove-destination --no-preserve=ownership icons/Ember-Icons /root/.local/share/icons/Ember-Icons
cp -rPT --remove-destination --no-preserve=ownership icons/Ember-Icons-Dark /root/.local/share/icons/Ember-Icons-Dark
echo "Done. Close and reopen Btrfs Assistant to see it."
