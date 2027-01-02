#!/bin/bash
# Ember for KDE Plasma 6
#   ./install.sh              install everything, dark mode
#   ./install.sh --light      same, light mode
#   ./install.sh --no-taskbar leave your taskbar alone
# Do not run with sudo. Undo with ./undo.sh
set -u
cd "$(dirname "$(readlink -f "$0")")" || exit 1
mode=dark; taskbar=1
for a in "$@"; do case "$a" in
  --light) mode=light ;; --dark) mode=dark ;; --no-taskbar) taskbar=0 ;;
  *) echo "Unknown option: $a"; sed -n '3,6p' "$0"; exit 1 ;; esac; done
say() { printf '\n\033[1;33m%s\033[0m\n' "$1"; }
die() { printf '\033[1;31m%s\033[0m\n' "$1" >&2; exit 1; }

[ "$(id -u)" -ne 0 ] || die "Run this as yourself, without sudo."
for c in plasma-apply-lookandfeel plasma-apply-wallpaperimage kwriteconfig6 kreadconfig6 busctl; do
  command -v $c >/dev/null || die "Could not find $c. This needs KDE Plasma 6."; done
if ! busctl --user status org.kde.plasmashell >/dev/null 2>&1; then
  die "The Plasma desktop is not running. Log in to KDE Plasma first, then run this again."; fi

data="${XDG_DATA_HOME:-$HOME/.local/share}"; conf="${XDG_CONFIG_HOME:-$HOME/.config}"
keep="$data/ember-kde-backup"
files="kdeglobals kwinrc plasmarc plasmashellrc plasma-org.kde.plasma.desktop-appletsrc kscreenlockerrc ksplashrc kcminputrc konsolerc"
if [ ! -e "$keep/done" ]; then
  say "Saving your current look"
  mkdir -p "$keep"
  for f in $files; do [ -e "$conf/$f" ] && cp -p "$conf/$f" "$keep/$f"; done
  [ -d "$conf/kdedefaults" ] && cp -rpT "$conf/kdedefaults" "$keep/kdedefaults"
  touch "$keep/done"
  echo "Saved in $keep"
else echo "Your original look is already saved in $keep"; fi

say "Copying files"
mkdir -p "$data"
old="$data/icons/Ember-Icons"   # the first icon pack had mistakes, so set it aside
[ -d "$old" ] && [ ! -e "$old/NOTICE.txt" ] && mv "$old" "$keep/first-Ember-Icons-$(date +%Y%m%d-%H%M%S)"
cp -rT color-schemes "$data/color-schemes" &&
cp -rT plasma "$data/plasma" &&
cp -rT wallpapers "$data/wallpapers" &&
cp -rT konsole "$data/konsole" &&
mkdir -p "$data/aurorae" && cp -rT aurorae "$data/aurorae" &&
sh icons/clean-old.sh "$data/icons/Ember-Icons" &&
mkdir -p "$data/icons" && cp -rPT --remove-destination icons/Ember-Icons "$data/icons/Ember-Icons" &&
cp -rPT --remove-destination icons/Ember-Icons-Dark "$data/icons/Ember-Icons-Dark" || die "Copying failed. Nothing has been switched on yet."
sh icons/link-apps.sh "$data/icons" /usr/share/applications /usr/local/share/applications "$data/applications"
chmod -R u+rwX "$data/plasma/plasmoids/org.ember.launcher" "$data/plasma/plasmoids/org.ember.quicksettings"
command -v kbuildsycoca6 >/dev/null && kbuildsycoca6 >/dev/null 2>&1

say "Turning on Ember ($mode)"
plasma-apply-lookandfeel --apply "org.ember.$mode" || die "KDE refused the theme. Run ./undo.sh to go back."
# Window buttons. The part of KDE that draws them comes with KWin on Arch and CachyOS.
if [ -n "$(find /usr/lib /usr/lib64 -path '*org.kde.kdecoration3/org.kde.kwin.aurorae*.so' -print -quit 2>/dev/null)" ]; then
  engine=org.kde.kwin.aurorae
  [ -n "$(find /usr/lib /usr/lib64 -name 'org.kde.kwin.aurorae.v2.so' -print -quit 2>/dev/null)" ] && engine=org.kde.kwin.aurorae.v2
  kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library $engine
  kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme "__aurorae__svg__Ember${mode^}"
  busctl --user call org.kde.KWin /KWin org.kde.KWin reconfigure >/dev/null 2>&1
else echo "Window buttons: install the package called aurorae, then run this again to get the Ember ones."; fi
plasma-apply-wallpaperimage "$data/wallpapers/Ember" >/dev/null || echo "Wallpaper: pick Ember yourself in Desktop settings."
kwriteconfig6 --file kscreenlockerrc --group Greeter --key WallpaperPlugin org.kde.image
kwriteconfig6 --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key Image "file://$data/wallpapers/Ember/"

if [ -z "$(kreadconfig6 --file konsolerc --group 'Desktop Entry' --key DefaultProfile)" ] || [[ "$(kreadconfig6 --file konsolerc --group 'Desktop Entry' --key DefaultProfile)" == Ember* ]]; then
  kwriteconfig6 --file konsolerc --group 'Desktop Entry' --key DefaultProfile "Ember${mode^}.profile"
else echo "Konsole keeps your own profile. Ember colors are in its Appearance settings."; fi

# Names of the apps that show a tray icon now, as a JavaScript list
tray_apps() {
  local w=org.kde.StatusNotifierWatcher item out=""
  for item in $(busctl --user --json=short get-property $w /StatusNotifierWatcher $w RegisteredStatusNotifierItems 2>/dev/null | grep -o '"[^"]*/[^"]*"' | tr -d '"'); do
    id=$(busctl --user --json=short --timeout=2 get-property "${item%%/*}" "/${item#*/}" org.kde.StatusNotifierItem Id 2>/dev/null | sed -n 's/.*"data":\(".*"\)}$/\1/p')
    [ -n "$id" ] && out="$out${out:+, }$id"
  done
  printf '%s' "$out"
}
script() { local s new; s=$(cat "$1"); new="var running = [$(tray_apps)];"; printf '%s' "${s/"var running = [];"/"$new"}"; }

if [ $taskbar = 1 ]; then
  say "Setting up the taskbar"
  if grep -q '^plugin=org.ember.launcher$' "$conf/plasma-org.kde.plasma.desktop-appletsrc" 2>/dev/null; then
    if busctl --user --timeout=30 call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s "$(script update-taskbar.js)" >/dev/null; then
      sleep 4
      busctl --user --timeout=30 call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s "$(cat order-taskbar.js)" >/dev/null
      sleep 12; echo "Your Ember taskbar is up to date."
    else echo "Could not update your Ember taskbar. Run ./install.sh again after you log back in."; fi
  elif busctl --user --timeout=30 call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s "$(script panel.js)" >/dev/null; then
    # Plasma saves the new taskbar a little later. Wait until every part is on disk.
    rc="$conf/plasma-org.kde.plasma.desktop-appletsrc"; ok=0
    printf 'Waiting for Plasma to save it'
    for i in $(seq 1 30); do
      sleep 1; printf .
      if grep -q '^plugin=org.ember.launcher$' "$rc" && grep -q '^plugin=org.ember.quicksettings$' "$rc" && grep -q '^plugin=org.ember.battery$' "$rc" &&
         grep -q '^plugin=org.kde.plasma.systemtray$' "$rc" &&
         grep -q '^plugin=org.ember.clock$' "$rc"; then ok=1; break; fi
    done; echo
    sleep 5
    if [ $ok = 1 ]; then echo "Done. Your pinned apps came along."
    else echo "The taskbar is on, but Plasma has not saved all of it. Wait a minute before you log out."; fi
  else echo "The taskbar step did not work. Everything else is on."; fi
fi
# ---- monitor picker (Meta+P, or plugging in a monitor)
say "Setting up the monitor picker"
picker() {
  local unit=plasma-kscreen-osd.service bin dir="$data/ember-kde/monitor-picker" drop log pid bus="org.kde.kscreen.osdService"
  drop="$conf/systemd/user/$unit.d"
  bin=$(systemctl --user cat $unit 2>/dev/null | sed -n 's/^ExecStart=//p' | tail -1)
  [ -n "$bin" ] && [ -x "$bin" ] || { echo "This Plasma version starts its picker another way, so it keeps KDE's buttons."; return; }
  mkdir -p "$dir" && cp -rT monitor-picker "$dir" || return
  # Try the new buttons once, before switching them on. You will see the picker for a moment.
  systemctl --user stop $unit 2>/dev/null
  log=$(mktemp)
  QML_IMPORT_PATH="$dir" QT_FORCE_STDERR_LOGGING=1 "$bin" >"$log" 2>&1 & pid=$!
  for i in 1 2 3 4 5 6; do sleep 0.5; busctl --user status $bus >/dev/null 2>&1 && break; done
  busctl --user --timeout=5 call $bus /org/kde/kscreen/osdService $bus showActionSelector >/dev/null 2>&1; r=$?
  sleep 2
  kill -0 $pid 2>/dev/null || r=1
  busctl --user --timeout=5 call $bus /org/kde/kscreen/osdService $bus hideOsd >/dev/null 2>&1
  kill $pid 2>/dev/null; wait $pid 2>/dev/null
  if [ $r = 0 ] && ! grep -qiE 'not ready|not a type|not installed|Cannot assign|Type .* unavailable|failed to load' "$log"; then
    mkdir -p "$drop"
    printf '# Ember: labeled buttons for the monitor picker. Delete this file to go back.\n[Service]\nEnvironment="QML_IMPORT_PATH=%s"\n' "$dir" > "$drop/ember.conf"
    systemctl --user daemon-reload
    echo "Done. Press Meta+P (the Windows key and P) to see it."
  else
    [ -e "$drop/ember.conf" ] && mv "$drop/ember.conf" "$drop/ember.off"
    systemctl --user daemon-reload
    echo "The new buttons did not pass the check, so the picker keeps KDE's buttons. It still works."
  fi
  mv "$log" "$data/ember-kde/monitor-picker-check.log"
}
picker

# ---- Plasma keeps old widgets and icons in memory, so start the desktop again
say "Restarting the desktop"
echo "The taskbar disappears for a moment. Your open windows stay."
rm -f "${XDG_CACHE_HOME:-$HOME/.cache}/icon-cache.kcache"   # KDE rebuilds this by itself
busctl --user emit /KIconLoader org.kde.KIconLoader iconChanged i 0 2>/dev/null
up() { busctl --user status org.kde.plasmashell >/dev/null 2>&1; }
if systemctl --user is-active --quiet plasma-plasmashell.service 2>/dev/null; then
  systemctl --user restart plasma-plasmashell.service
else
  busctl --user --timeout=5 call org.kde.plasmashell /MainApplication org.qtproject.Qt.QCoreApplication quit >/dev/null 2>&1
  for i in $(seq 1 10); do up || break; sleep 1; done
  up || setsid plasmashell >/dev/null 2>&1 < /dev/null &
fi
sleep 2; for i in $(seq 1 15); do up && break; sleep 1; done
up || echo "The desktop did not come back by itself. Log out and back in."

say "All set"
echo "Apps that are open now get their new icons when you close and reopen them."
echo "To go back: ./undo.sh"
