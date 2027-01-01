# Sunup Panels and Icons

Panels, widgets and icons for KDE Plasma 6, in a warm sunrise style with light
and dark modes. The theme shows up in KDE as **Ember**.

![Ember Dark with Quick Settings open](plasma/look-and-feel/org.ember.dark/contents/previews/fullscreenpreview.jpg)

![Ember Light with Quick Settings open](plasma/look-and-feel/org.ember.light/contents/previews/fullscreenpreview.jpg)

<details>
<summary>Battery ring and monitor picker</summary>

![Battery ring and monitor picker in dark and light](docs/battery-and-monitor-picker.png)

</details>

## Install

You need KDE Plasma 6. Log in to Plasma, then clone this repo and run the
installer from inside the folder:

    cd sunup-panels-and-icons
    ./install.sh

Do not use sudo. Then log out and back in once.

- Light mode: `./install.sh --light`
- Back to dark: `./install.sh --dark`
- Keep your own taskbar: `./install.sh --no-taskbar`

## Btrfs Assistant and other administrator apps

Apps that run as administrator cannot see your settings, so they need one more step:

    sudo ./admin-apps.sh

Use `--light` for light mode, or `--undo` to turn it off. KDE Partition Manager
does not need this.

## Go back

    ./undo.sh

Your look from before the first install is saved automatically in
`~/.local/share/ember-kde-backup`. Undo brings it back. The Ember files stay
on the computer but are switched off.

## What is in here

| Part | What it does |
|---|---|
| Colors | Ember Dark and Ember Light for KDE apps |
| Plasma theme | Rounded popups, notifications, taskbar, one mark per open app |
| Icons | 188 apps, 13 folders, 11 file types |
| Ember Start Menu | Search, pinned apps, recent files, power buttons |
| Ember Quick Settings | Wi-Fi, Bluetooth, night light, do not disturb, airplane mode, power saver, sound, brightness, media |
| Battery ring | A yellow ring around the exact percent. Red at 15% and under, a bolt while charging. Click it for time left. On a thin taskbar (under 40 pixels) it turns into a regular battery. |
| Monitor picker | Labeled buttons for Meta+P and for plugging in a monitor |
| Volume, mic and brightness pop-ups | A small pill with an amber bar |
| Wallpaper | Sunrise in light and dark, up to 5120 x 1440 |
| Konsole colors | Used unless you already chose your own Konsole profile |

## Good to know

- Right-click an app in the start menu to pin or unpin it.
- Night light turns on right away the first time. If you set a schedule in
  System Settings, the button follows that schedule.
- Airplane mode turns off Wi-Fi and Bluetooth, and remembers what was on.
- Monitor picker: press Meta+P (the Windows key and P). Press it again or use the
  arrow keys to move, Enter to choose, 1 to 6 to jump straight to one, Esc to cancel.
- If the picker ever stops opening after a big KDE update, delete
  `~/.config/systemd/user/plasma-kscreen-osd.service.d/ember.conf`, then log out
  and back in. KDE's own buttons come back.
- The login screen (before you sign in) is not changed.

## Changing the icons

Firefox, Chrome, Chromium, VLC, Blender, Spotify, Steam, Telegram and Discord are
drawn by a script, with separate simpler drawings for 16, 22 and 24 pixels:

    python3 icon-source/build.py

It needs `rsvg-convert` (the package is called `librsvg` or `librsvg2-bin`).

## License

- Widgets and Plasma theme: GPL-3.0-or-later, see [LICENSE](LICENSE)
- Wallpaper: CC-BY-SA-4.0
- Small toolbar icons: unchanged copies from
  [KDE Breeze Icons](https://invent.kde.org/frameworks/breeze-icons), LGPL-3.0-or-later,
  see [the license](icons/Ember-Icons/LICENSE-Breeze-icons.txt) and [notice](icons/Ember-Icons/NOTICE.txt)
- App logos belong to their owners, see the [notice](icons/Ember-Icons/NOTICE.txt)
