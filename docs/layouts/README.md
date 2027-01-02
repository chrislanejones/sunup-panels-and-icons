[← Back to the main page](../../README.md) · [Icons](../icons/README.md)

# Layouts

These pictures are from KDE Plasma 6.6 with sample Wi-Fi, battery and sound values.

## Taskbar

Start button and apps in the middle, tray and clock on the right. The icons near
the clock stay about the same size as each other at any taskbar height. The battery
ring is a little bigger so its number is readable. The arrow on a tile opens the
rest of the tray icons.

Only the arrow, Quick Settings, the battery ring and the clock stay on the taskbar.

![The icons near the clock on taskbars 32, 40, 48 and 64 pixels tall](../images/taskbar-heights.png)

To change the height, right-click the taskbar and choose **Show Panel Configuration**.
There you can also drag the start button to the left. Updates leave it where you put it.

**The clock** shows the time over the date. Click it for a [calendar](#calendar). It has no extra
time zones or calendar events. If you need those, right-click it, choose **Show
Alternatives**, and pick KDE's Digital Clock. Updates keep that too.

**Show desktop** is not on the taskbar. Meta+D (the Windows key and D) does the same.
To get the button back, right-click the taskbar, choose **Add or Manage Widgets**,
and add **Ember Show Desktop**.

## Tray icons

Everything else near the clock is behind the arrow.

| Dark | Light |
|---|---|
| ![Tray icons, dark](../images/tray-dark.jpg) | ![Tray icons, light](../images/tray-light.jpg) |

To bring one back to the taskbar, right-click the arrow, choose **Configure System
Tray**, open **Entries**, and set it to **Always shown**. Updates leave it there. An app
you install later may show its icon on the taskbar. Hide it on that same page.

## Start menu

- **Pinned** is what you see first. Right-click an app to pin or unpin it.
- **Categories** lists your apps by kind, A to Z. Click a kind on the left to jump to it.
- **All apps** shows every app as a grid, A to Z.
- **Recent** sits right under your pinned apps. **Clear recent** empties it.

Tab moves to the buttons and Enter presses them.

| Dark | Light |
|---|---|
| ![Start menu, dark](../images/start-menu-dark.jpg) | ![Start menu, light](../images/start-menu-light.jpg) |

| Categories | All apps |
|---|---|
| ![Apps by category](../images/start-menu-categories.jpg) | ![All apps](../images/start-menu-all-apps.jpg) |

## Quick Settings

| Dark | Light |
|---|---|
| ![Quick Settings, dark](../images/quick-settings-dark.jpg) | ![Quick Settings, light](../images/quick-settings-light.jpg) |

- Night light turns on right away the first time. If you set a schedule in
  System Settings, the button follows that schedule.
- Airplane mode turns off Wi-Fi and Bluetooth, and remembers what was on.

- The arrow on **Wi-Fi** and **Bluetooth** opens Connected, Saved and Nearby.
  Press one to connect, forget it, or set whether it connects automatically.
  Bluetooth searches while it is open, so you can pair new devices there.
- **Speaker** and **Microphone** are tiles. Press one to mute or unmute it. Its
  arrow lists what is plugged in, with volume, and a left and right speaker test.
- The **bell** at the left of the taskbar opens what you missed, with the
  weather for up to four towns underneath. **Weather updates** is off until you
  turn it on. It then shows the weather every two hours, warns of rough weather
  in the forecast, and on Thursday or Friday tells you about the weekend. These
  are not official warnings.
- The drawer's **Clipboard** tab lists what you copied. Click one to copy it again.
- **Taskbar** switches between Classic, Floating and Compact.
- Quick Settings opens as a bar down the right side of the screen.
- **Night light** has an arrow for warmth and for when it runs.
- With two or more keyboard layouts, a flag shows at the top of Quick Settings.
  Press it to switch.
- **Keep awake**, the coffee cup, stops the computer sleeping.
- The 3×3 button opens the other status icons as tiles, three to a row. Trash,
  disk quota, weather report, Bluetooth, display configuration, brightness, audio volume, networks, the microphone-in-use icon, keyboard layout, clipboard, power and battery, and notifications
  are left out. **Do not disturb** is also at the bottom of the bell's sidebar.
- **Notifications** picks the spot on the taskbar or KDE's pop-ups.

## Calendar

| Dark | Light |
|---|---|
| ![Calendar, dark](../images/calendar-dark.jpg) | ![Calendar, light](../images/calendar-light.jpg) |

Click the month or the year at the top to jump to another one, or use the Days,
Months and Years buttons underneath. The arrows move by a month, a year or 12
years to match. Esc goes back to the days. The small clock button opens the date
and time settings.
The bottom row picks how many months show: this one, with last month, with next
month, or all three.

The globe button swaps the calendar for a map of where it is day and night. Drag
the slider to see up to 12 hours either way, or press play. It uses AM and PM or
24 hours, whichever your system does.

## Window buttons

Minimize is a minus, maximize is a square and close is an X. To use KDE's again, open
System Settings, go to **Colors & Themes**, then **Window Decorations**, and pick Breeze.
The next install or change of mode turns the Ember ones back on.

![System Settings with the Ember window buttons and icons](../images/settings-dark.jpg)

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

Press Meta+P again or use the arrow keys to move, Enter to choose, 1 to 5 to jump
straight to one, and Esc to cancel. Tab moves to Display settings and Cancel, the
two buttons under the choices.

If the picker ever stops opening after a big KDE update, delete
`~/.config/systemd/user/plasma-kscreen-osd.service.d/ember.conf`, then log out
and back in. KDE's own buttons come back.

[← Back to the main page](../../README.md)
