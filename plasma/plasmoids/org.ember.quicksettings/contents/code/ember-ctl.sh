#!/bin/bash
# Small helper for the Ember Quick Settings widget.
#   ember-ctl.sh state            prints key=value lines
#   ember-ctl.sh set <what> <value>
# Needs no root. Anything that is missing on this computer is reported as "none".
export LC_ALL=C.UTF-8
run="${XDG_RUNTIME_DIR:-/tmp}"
have() { command -v "$1" >/dev/null 2>&1; }
t() { timeout 2 "$@" 2>/dev/null; }

PP="org.freedesktop.UPower.PowerProfiles /org/freedesktop/UPower/PowerProfiles org.freedesktop.UPower.PowerProfiles ActiveProfile"
SB=org.kde.ScreenBrightness
SBP=/org/kde/ScreenBrightness
OLD="org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement/Actions/BrightnessControl org.kde.Solid.PowerManagement.Actions.BrightnessControl"

wifi() { have nmcli || { echo none; return; }
  case "$(t nmcli -t -f WIFI-HW,WIFI radio)" in
    missing:*) echo none ;; *:enabled) echo on ;; *:disabled) echo off ;; *) echo none ;; esac; }
bt() { have bluetoothctl || { echo none; return; }
  case "$(t bluetoothctl show | grep -m1 'Powered:')" in *yes*) echo on ;; *no*) echo off ;; *) echo none ;; esac; }
night() { case "$(t busctl --user get-property org.kde.KWin /org/kde/KWin/NightLight org.kde.KWin.NightLight enabled)" in
    *true) echo on ;; *false) echo off ;; *) echo none ;; esac; }
dnd() { case "$(t busctl --user get-property org.freedesktop.Notifications /org/freedesktop/Notifications org.freedesktop.Notifications Inhibited)" in
    *true) echo on ;; *false) echo off ;; *) echo none ;; esac; }
saver() { case "$(t busctl --system get-property $PP)" in *power-saver*) echo on ;; s*) echo off ;; *) echo none ;; esac; }
displays() { t busctl --user get-property $SB $SBP $SB DisplaysDBusNames | grep -o '"[^"]*"' | tr -d '"'; }
num() { awk '{print $2}'; }

brightness() {
  local d max cur
  for d in $(displays); do
    max=$(t busctl --user get-property $SB $SBP/$d $SB.Display MaxBrightness | num)
    cur=$(t busctl --user get-property $SB $SBP/$d $SB.Display Brightness | num)
    [ "${max:-0}" -gt 0 ] && { echo $(( (cur * 100 + max / 2) / max )); return; }
  done
  max=$(t busctl --user call $OLD brightnessMax | num); cur=$(t busctl --user call $OLD brightness | num)
  [ "${max:-0}" -gt 0 ] && echo $(( (cur * 100 + max / 2) / max )) || echo none
}
volume() { have wpctl || { echo none; return; }
  local v; v=$(t wpctl get-volume @DEFAULT_AUDIO_SINK@)
  [ -n "$v" ] && awk '{printf "%d\n", $2 * 100 + 0.5}' <<<"$v" || echo none; }

# Where notifications show: on the taskbar (bar) or as KDE's pop-ups (popup).
# Says none when the taskbar has no notification spot.
shell="org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s"
spots='panels().forEach(function (p) { p.widgets("org.ember.notice").forEach(function (w) { w.currentConfigGroup = ["General"]; '
notices() {
  case "$(t busctl --user call $shell "$spots print(String(w.readConfig('popups', false)) + ';') }) })")" in
    *true*) echo popup ;; *false*) echo bar ;; *) echo none ;; esac; }

# How the taskbar looks: classic (full width), floating, or compact (thinner).
# Only the taskbar with the Ember start button. Says none without one.
mine='panels().forEach(function (p) { if (!p.widgets("org.ember.launcher").length) return; '
look() {
  case "$(t busctl --user call $shell "$mine print(p.floating ? 'is-floating' : p.height <= 38 ? 'is-compact' : 'is-classic') })")" in
    *is-floating*) echo floating ;; *is-compact*) echo compact ;; *is-classic*) echo classic ;; *) echo none ;; esac; }

case "$1" in
state)
  w=$(wifi); b=$(bt)
  echo "wifi=$w"
  [ "$w" = on ] && echo "ssid=$(t nmcli -t -f ACTIVE,SSID dev wifi list --rescan no | sed -n 's/^yes://p' | head -1)"
  echo "bt=$b"
  [ "$b" = on ] && echo "btdev=$(t bluetoothctl devices Connected | head -1 | cut -d' ' -f3-)"
  echo "night=$(night)"; echo "dnd=$(dnd)"; echo "saver=$(saver)"
  if [ "$w" = none ] && [ "$b" = none ]; then echo air=none
  elif [ "$w" != on ] && [ "$b" != on ]; then echo air=on; else echo air=off; fi
  echo "notices=$(notices)"
  echo "taskbar=$(look)"
  echo "volume=$(volume)"
  have wpctl && t wpctl get-volume @DEFAULT_AUDIO_SINK@ | grep -q MUTED && echo muted=on || echo muted=off
  echo "brightness=$(brightness)"
  for p in "${EMBER_POWER_DIR:-/sys/class/power_supply}"/BAT*; do
    [ -r "$p/capacity" ] && { echo "battery=$(cat "$p/capacity")"; echo "charging=$(cat "$p/status")"; break; }
  done ;;
set)
  v=$3
  case "$2" in
  wifi) nmcli radio wifi "$v" ;;
  bt) [ "$v" = on ] && have rfkill && rfkill unblock bluetooth; t bluetoothctl power "$v" >/dev/null ;;
  night)
    [ "$v" = on ] && a=true || a=false
    # No schedule chosen yet? Then "on" means on right now.
    if [ "$v" = on ] && [ -z "$(kreadconfig6 --file kwinrc --group NightColor --key Mode)" ]; then
      kwriteconfig6 --notify --file kwinrc --group NightColor --key Mode Constant; fi
    kwriteconfig6 --notify --file kwinrc --group NightColor --key Active --type bool $a ;;
  saver) [ "$v" = on ] && p=power-saver || p=balanced; busctl --system set-property $PP s $p ;;
  air)
    if [ "$v" = on ]; then
      { wifi; bt; } > "$run/ember-air"
      nmcli radio all off; t bluetoothctl power off >/dev/null
    else
      w=on; b=on; [ -r "$run/ember-air" ] && { read -r w; read -r b; } < "$run/ember-air"
      nmcli radio all on; [ "$w" = off ] && nmcli radio wifi off
      [ "$b" = on ] && "$BASH" "$0" set bt on
    fi ;;
  volume) wpctl set-volume @DEFAULT_AUDIO_SINK@ "${v//[^0-9]/}%" ;;
  taskbar)
    # Classic goes back to the height you had, so note it down on the way out.
    keep='p.currentConfigGroup = ["Ember"]; '
    leave='if (!p.floating && p.height > 38) p.writeConfig("height", p.height); '
    case "$v" in
      floating) do="$leave p.floating = true; p.height = 42;" ;;
      compact) do="$leave p.floating = false; p.height = 36;" ;;
      classic) do='p.floating = false; p.height = Number(p.readConfig("height", 42)) || 42;' ;;
      *) exit 0 ;;
    esac
    t busctl --user call $shell "$mine $keep $do })" >/dev/null ;;
  notices)
    [ "$v" = popup ] && a=true || a=false
    t busctl --user call $shell "$spots w.writeConfig('popups', $a); w.reloadConfig() }) })" >/dev/null ;;
  mute) wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle ;;
  brightness)
    v=${v//[^0-9]/}; done_=
    for d in $(displays); do
      max=$(t busctl --user get-property $SB $SBP/$d $SB.Display MaxBrightness | num)
      [ "${max:-0}" -gt 0 ] && t busctl --user call $SB $SBP/$d $SB.Display SetBrightness iu $(( max * v / 100 )) 1 >/dev/null && done_=1
    done
    [ -z "$done_" ] && { max=$(t busctl --user call $OLD brightnessMax | num)
      t busctl --user call $OLD setBrightnessSilent i $(( ${max:-0} * v / 100 )) >/dev/null; } ;;
  esac ;;
esac
exit 0
