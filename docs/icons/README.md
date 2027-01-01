[← Back to the main page](../../README.md) · [Layouts](../layouts/README.md)

# Icons

App icons are colorful. System icons are simple, one color, and change with light
and dark mode. Folders are golden.

## System icons

Wi-Fi, sound, battery, power, windows and arrows, drawn as one family.

![System icons in dark mode](../images/system-icons-dark.png)

![System icons in light mode](../images/system-icons-light.png)

Wi-Fi, volume, mobile data and battery also have versions for each level. Low
battery turns red.

## App icons

![All app icons](../images/app-icons.png)

Nine of them have separate, simpler drawings for small sizes, so they stay clear
on a thin taskbar:

![Nine app icons at 256, 48, 24 and 16 pixels](../images/app-icon-sizes.png)

## Folders

![Folder icons](../images/folders.png)

## File types

![File type icons](../images/file-types.png)

## Changing the icons

| To change | Edit, then run | Needs |
|---|---|---|
| System icons | `python3 icon-source/build_system.py` | `shapely` (Python) |
| Firefox, Chrome, Chromium, VLC, Blender, Spotify, Steam, Telegram, Discord | `python3 icon-source/build.py` | `rsvg-convert` |
| The pictures on this page | `python3 icon-source/build_gallery.py` | `PySide6` (Python) |

The other app icons, folders and file types are finished PNG files in
`icons/Ember-Icons`.

App logos belong to their owners. See the [notice](../../icons/Ember-Icons/NOTICE.txt).

[← Back to the main page](../../README.md)
