#!/bin/bash
# Lists KDE Connect's devices, one per line: id, paired, reachable, name (tab separated).
k="busctl --user --timeout=3"
for id in $($k call org.kde.kdeconnect /modules/kdeconnect org.kde.kdeconnect.daemon devices bb false false 2>/dev/null | grep -o '"[A-Za-z0-9_-]*"' | tr -d '"'); do
  get() { $k get-property org.kde.kdeconnect "/modules/kdeconnect/devices/$id" org.kde.kdeconnect.device "$1" 2>/dev/null; }
  paired=$(get isPaired); reach=$(get isReachable); name=$(get name)
  name=${name#s \"}; name=${name%\"}
  printf '%s\t%s\t%s\t%s\n' "$id" "${paired#b }" "${reach#b }" "${name//[$'\t\n']/ }"
done
