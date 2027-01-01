[← Back to the main page](../../README.md) · [Icons](../icons/README.md)

# Layouts

These pictures are from KDE Plasma 6.6 with sample Wi-Fi, battery and sound values.

## Taskbar

Start button on the left, apps in the middle, tray and clock on the right. The
icons near the clock stay about the same size as each other at any taskbar
height. The battery ring is a little bigger so its number is readable, and it
turns into a regular battery on a taskbar under 40 pixels.

![The icons near the clock on taskbars 32, 40, 48 and 64 pixels tall](../images/taskbar-heights.png)

To change the height, right-click the taskbar and choose **Show Panel Configuration**.

## Start menu

Search, pinned apps, recent files and power buttons. Right-click an app to pin or
unpin it.

| Dark | Light |
|---|---|
| ![Start menu, dark](../images/start-menu-dark.jpg) | ![Start menu, light](../images/start-menu-light.jpg) |

## Quick Settings

| Dark | Light |
|---|---|
| ![Quick Settings, dark](../images/quick-settings-dark.jpg) | ![Quick Settings, light](../images/quick-settings-light.jpg) |

- Night light turns on right away the first time. If you set a schedule in
  System Settings, the button follows that schedule.
- Airplane mode turns off Wi-Fi and Bluetooth, and remembers what was on.

## Battery ring

The ring is there when the laptop runs on its battery, so you know when to get the
charger. Plugged in, it becomes a battery with a lightning bolt. At 100% without the
charger, it is a plain full battery.

Click it for the percent and the time left. It turns red at 15% and under.

| On battery | On the charger | Low battery |
|---|---|---|
| ![Battery, dark](../images/battery-dark.jpg) | ![Charging, dark](../images/battery-charging.jpg) | ![Low battery, light](../images/battery-light.jpg) |

## Monitor picker

Press Meta+P (the Windows key and P), or plug in a monitor.

![Monitor picker, dark](../images/monitor-picker-dark.jpg)

![Monitor picker, light](../images/monitor-picker-light.jpg)

Press Meta+P again or use the arrow keys to move, Enter to choose, 1 to 6 to jump
straight to one, and Esc to cancel.

If the picker ever stops opening after a big KDE update, delete
`~/.config/systemd/user/plasma-kscreen-osd.service.d/ember.conf`, then log out
and back in. KDE's own buttons come back.

[← Back to the main page](../../README.md)
