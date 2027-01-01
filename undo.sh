#!/bin/bash
# Puts your KDE back to how it looked before Ember.
#   ./undo.sh            restore settings, keep the Ember files installed
set -u
[ "$(id -u)" -ne 0 ] || { echo "Run this as yourself, without sudo."; exit 1; }
data="${XDG_DATA_HOME:-$HOME/.local/share}"; conf="${XDG_CONFIG_HOME:-$HOME/.config}"
keep="$data/ember-kde-backup"
[ -e "$keep/done" ] || { echo "No saved look found in $keep. Nothing was changed."; exit 1; }
echo "This restores the look saved in $keep."
echo "Changes you made to your desktop or taskbar since then will be lost."
read -r -p "Go ahead? [y/N] " a; [ "$a" = y ] || [ "$a" = Y ] || { echo "Nothing was changed."; exit 0; }
unit=plasma-plasmashell.service
up() { busctl --user status org.kde.plasmashell >/dev/null 2>&1; }
if systemctl --user is-active --quiet $unit 2>/dev/null; then managed=1; systemctl --user stop $unit
else managed=0
  busctl --user --timeout=3 call org.kde.plasmashell /MainApplication org.qtproject.Qt.QCoreApplication quit >/dev/null 2>&1
  for i in 1 2 3 4; do up || break; sleep 1; done
  up && pkill -TERM -u "$(id -u)" -x plasmashell
  for i in 1 2 3 4 5; do up || break; sleep 1; done
  up && pkill -KILL -u "$(id -u)" -x plasmashell
fi
for i in 1 2 3 4 5 6 7 8; do up || break; sleep 1; done
if up; then echo "Could not stop the desktop, so nothing was changed. Log out, log in and try again."; exit 1; fi
sleep 1
osd="$conf/systemd/user/plasma-kscreen-osd.service.d/ember.conf"
if [ -e "$osd" ]; then mv "$osd" "${osd%.conf}.off"; systemctl --user daemon-reload 2>/dev/null; systemctl --user stop plasma-kscreen-osd.service 2>/dev/null; fi
now="$keep/ember-settings-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$now"
for n in kdeglobals kwinrc plasmarc plasmashellrc plasma-org.kde.plasma.desktop-appletsrc kscreenlockerrc ksplashrc kcminputrc konsolerc kdedefaults; do
  [ -e "$conf/$n" ] && mv "$conf/$n" "$now/$n"
  [ -e "$keep/$n" ] && cp -rpT "$keep/$n" "$conf/$n"
done
if [ $managed = 1 ]; then systemctl --user start $unit
else setsid plasmashell >/dev/null 2>&1 < /dev/null & fi
busctl --user call org.kde.KWin /KWin org.kde.KWin reconfigure >/dev/null 2>&1
mv "$keep/done" "$keep/restored-$(date +%Y%m%d-%H%M%S)"
echo "Your Ember settings were kept in $now, in case you want them."
echo "Restored. Log out and back in to finish."
