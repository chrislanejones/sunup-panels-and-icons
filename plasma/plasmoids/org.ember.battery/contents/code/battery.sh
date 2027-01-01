#!/bin/bash
# Prints: percent, status, minutes left (or until full). Prints nothing without a battery.
base="${EMBER_POWER_DIR:-/sys/class/power_supply}"
rd() { [ -r "$1" ] && read -r x < "$1" && echo "$x"; }
now=0; full=0; rate=0; st=; n=0; cap=0
for b in "$base"/BAT*; do
  [ -r "$b/capacity" ] || continue
  n=$((n + 1)); cap=$((cap + $(rd "$b/capacity")))
  s=$(rd "$b/status"); case "$st" in ''|Full|'Not charging'|Unknown) st=$s ;; esac
  if [ -r "$b/energy_now" ]; then e=energy; p=power; else e=charge; p=current; fi
  a=$(rd "$b/${e}_now"); f=$(rd "$b/${e}_full"); r=$(rd "$b/${p}_now"); r=${r#-}
  now=$((now + ${a:-0})); full=$((full + ${f:-0})); rate=$((rate + ${r:-0}))
done
[ $n -gt 0 ] || exit 0
pct=$((cap / n)); [ $n -gt 1 ] && [ $full -gt 0 ] && pct=$(((now * 100 + full / 2) / full))
[ $pct -gt 100 ] && pct=100
min=-1
if [ $rate -gt 0 ]; then case "$st" in
  Discharging) min=$((now * 60 / rate)) ;;
  Charging) [ $full -gt $now ] && min=$(((full - now) * 60 / rate)) ;;
esac; fi
echo "$pct|$st|$min"
