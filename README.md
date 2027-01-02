# Sunup Panels and Icons

Panels, widgets and icons for KDE Plasma 6, in a warm sunrise style with light
and dark modes. The theme shows up in KDE as **Ember**.

**See more: [Icons](docs/icons/README.md) · [Layouts](docs/layouts/README.md)**

![Ember Dark with a file window and Quick Settings open](plasma/look-and-feel/org.ember.dark/contents/previews/fullscreenpreview.jpg)

![Ember Light with a file window and Quick Settings open](plasma/look-and-feel/org.ember.light/contents/previews/fullscreenpreview.jpg)

| [Icons](docs/icons/README.md) | [Layouts](docs/layouts/README.md) |
|---|---|
| [![System icons](docs/images/system-icons-dark.png)](docs/icons/README.md) | [![Start menu](docs/images/start-menu-dark.jpg)](docs/layouts/README.md) |
| App, system, folder and file icons | Taskbar, start menu, Quick Settings, calendar, battery and window buttons |

## Install

You need KDE Plasma 6 and git. Log in to Plasma, open a terminal, and run:

    git clone --depth 1 https://github.com/chrislanejones/sunup-panels-and-icons.git
    cd sunup-panels-and-icons
    ./install.sh

Do not use sudo. The taskbar restarts by itself at the end. Then log out and
back in so every app gets the new look.

You get this taskbar: the bell on the left, the start button and your apps in
the middle, then the 3×3 button, Quick Settings, battery and clock.

Quick Settings uses the usual KDE parts for Wi-Fi, Bluetooth and sound
(`plasma-nm`, `bluedevil`, `plasma-pa`). The speaker **Test** button needs the
sounds in `alsa-utils`. A full Plasma desktop normally has all of these.

**Tested on KDE Plasma 6.8.4.** Your widgets are ordinary Plasma widgets, but a
few extras restyle parts of KDE that it offers no setting for: the tray box and
its 3x3 button, taskbar notifications in place of pop-ups, and the monitor
picker. A Plasma update can undo these. You would most likely get KDE's plain
look back for that part, though this has not been tested on a newer version.

The installer saves your current look first, so you can [go back](#go-back).

- Light mode: `./install.sh --light`
- Back to dark: `./install.sh --dark`
- Keep your own taskbar: `./install.sh --no-taskbar`

## Btrfs Assistant and other administrator apps

Apps that run as administrator cannot see your settings, so they need one more step:

    sudo ./admin-apps.sh

Use `--light` for light mode, or `--undo` to turn it off. KDE Partition Manager
does not need this.

## Update

Get the new version and run the installer again. It updates your Ember taskbar too:

    git pull
    ./install.sh

Add `--light` if you use light mode, or `--no-taskbar` to leave the taskbar alone.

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
| [Icons](docs/icons/README.md) | 199 apps in dark and light, 15 places, 11 file types, and colored icons for System Settings and the tray |
| Window buttons | A plain minus, square and X |
| Ember Start Menu | Search, pinned apps, apps by category, all apps, recent files, power buttons |
| Ember Quick Settings | Wi-Fi and Bluetooth with their lists, night light, do not disturb, airplane mode, power saver, sound, brightness, speaker and microphone choice, notification and taskbar style, media |
| 3×3 button | The other status icons, as tiles |
| Battery ring | A yellow ring around the exact percent. Red at 15% and under. Plugged in, it stands upright with a lightning bolt inside. Click it for time left, to pick a power mode, and to see what is keeping the computer awake, with a button to unblock it. |
| Monitor picker | Labeled buttons for Meta+P and for plugging in a monitor |
| Notification slot | New notifications show at the left end of the taskbar, with an X to dismiss, instead of popping up. Urgent ones still pop up. Prefer KDE's pop-ups? Switch in Quick Settings. |
| Drawer | The bell at the left opens what you missed in the last 36 hours, with 3 days of weather for up to 4 towns underneath. Weather is off until you add a town; it comes from [Open-Meteo](https://open-meteo.com/). |
| Clock | Bold time over the date, both the same width. Click it for a calendar with one to three months, month and year pickers, and a day and night world map. |
| Show desktop button | Hides your windows, and brings them back. Not on the taskbar unless you add it. |
| Volume, mic and brightness pop-ups | A small pill with an amber bar |
| Wallpaper | Sunrise in light and dark, up to 5120 x 1440 |
| Konsole colors | Used unless you already chose your own Konsole profile |

## Good to know

- Tips for each part are on the [Layouts](docs/layouts/README.md) page.
- How to change the icons is on the [Icons](docs/icons/README.md) page.
- The login screen (before you sign in) is not changed.

## License

- Widgets and Plasma theme: GPL-3.0-or-later, see [LICENSE](LICENSE)
- Wallpaper: CC-BY-SA-4.0
- System icons are original. The remaining small toolbar icons are unchanged copies from
  [KDE Breeze Icons](https://invent.kde.org/frameworks/breeze-icons), LGPL-3.0-or-later,
  see [the license](icons/Ember-Icons/LICENSE-Breeze-icons.txt) and [notice](icons/Ember-Icons/NOTICE.txt)
- App logos belong to their owners, see the [notice](icons/Ember-Icons/NOTICE.txt)
