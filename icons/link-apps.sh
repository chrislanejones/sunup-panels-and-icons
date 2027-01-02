#!/bin/sh
# Used by install.sh. Some apps name their icon differently on each system. This
# reads the name from the app itself and links it to the Ember drawing.
icons=$1; shift          # the folder that holds Ember-Icons and Ember-Icons-Dark
for dir in "$@"; do
  for f in "$dir"/*.desktop; do
    [ -f "$f" ] || continue
    case "$(basename "$f" .desktop | tr 'A-Z' 'a-z')" in
      *cmake*) to=CMakeSetup ;; *lstopo*|*hwloc*) to=hwloc ;; *limine*) to=LimineSnapperSync ;;
      *vkcube*|*vulkan*cube*) to=vkcube ;; *vulkan*) to=vulkanCapsViewer ;;
      *qdbusviewer*) to=qdbusviewer ;; *linguist*) to=linguist ;; *qt*designer*|designer*) to=designer ;; *qt*assistant*|assistant*) to=assistant ;;
      *qv4l2*|*qvidcap*) to=qv4l2 ;; avahi-discover|bssh|bvnc) to=avahi-discover ;;
      *) continue ;; esac
    name=$(sed -n 's/^Icon=//p' "$f" | head -1)
    case "$name" in ''|*[!A-Za-z0-9._+-]*) continue ;; esac
    [ -e "$icons/Ember-Icons/48x48/apps/$name.png" ] && continue
    for size in "$icons"/Ember-Icons/*x*/apps "$icons"/Ember-Icons-Dark/*x*/apps; do
      [ -e "$size/$to.png" ] && ln -sf "$to.png" "$size/$name.png"
    done
  done
done
exit 0
