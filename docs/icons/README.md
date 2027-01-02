[← Back to the main page](../../README.md) · [Layouts](../layouts/README.md)

# Icons

App, settings and tray icons are colorful. The small icons inside menus and buttons are simple, one color, and change with light
and dark mode. Folders are golden.

## Settings and tray icons

System Settings and the icons behind the arrow use the same colored tiles.

![Settings and tray icons in dark mode](../images/settings-icons-dark.png)

![Settings and tray icons in light mode](../images/settings-icons-light.png)

Wi-Fi, volume, mobile data and battery also have versions for each level. Low
battery turns red.

## System icons

Power, windows, arrows and the Quick Settings buttons, drawn as one family.

![System icons in dark mode](../images/system-icons-dark.png)

![System icons in light mode](../images/system-icons-light.png)

## App icons

Every app icon has a dark version. Dark mode uses the dark ones and light mode
uses the light ones, and they switch when you change modes.

![App icons in dark mode](../images/app-icons-dark.png)

![App icons in light mode](../images/app-icons-light.png)

Nine of them have separate, simpler drawings for small sizes, so they stay clear
on a thin taskbar:

![Nine app icons at 256, 48, 24 and 16 pixels](../images/app-icon-sizes.png)

## Folders

![Folder icons](../images/folders.png)

There are also folder icons for code and git, such as `folder-git` for the folder
that holds your repositories. To use one, right-click a folder in Dolphin, choose
**Properties**, click the icon and search for it. Nothing is changed for you.

## File types

![File type icons](../images/file-types.png)

## Changing the icons

| To change | Edit, then run | Needs |
|---|---|---|
| Settings and tray icons | `python3 icon-source/tiles.py` | `shapely` (Python) and `rsvg-convert` |
| Window buttons | `python3 icon-source/build_windows.py` | `pillow`, `numpy` (Python) |
| System icons | `python3 icon-source/build_system.py` | `shapely` (Python) |
| Firefox, Chrome, Chromium, VLC, Blender, Spotify, Steam, Telegram, Discord, start button | `python3 icon-source/build.py` | `rsvg-convert` |
| Dark app icons, after changing any app, settings or tray icon | `python3 icon-source/build_dark.py` | `pillow`, `numpy` (Python) and `rsvg-convert` |
| The pictures on this page | `python3 icon-source/build_gallery.py` | `PySide6` (Python) |

The other app icons, folders and file types are finished PNG files in
`icons/Ember-Icons`. The dark ones are in `icons/Ember-Icons-Dark`.

App logos belong to their owners. See the [notice](../../icons/Ember-Icons/NOTICE.txt).

[← Back to the main page](../../README.md)
