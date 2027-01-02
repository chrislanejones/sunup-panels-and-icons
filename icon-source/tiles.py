#!/usr/bin/env python3
"""Colored tiles for System Settings and for the icons behind the taskbar arrow.

    python3 icon-source/tiles.py            # light ones, then run build_dark.py

Needs the Python package shapely, and rsvg-convert. build_system.py leaves these
names out, and build_dark.py draws the dark versions.
"""
import colorsys
import os
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from shapely import affinity

import build
import build_system as bs
from build_system import (BELL, CAMERA, CHIP, CLIPBOARD, CORNERS, DISPLAY, GAMEPAD, LOGOUT,
                          MOON, PAGE, PERSON, RUNE, VIDEO, SHIELD, SPEAKER, WAVES, SUN, TREE, USB,
                          USERS, VIDEO, WRENCH, Icon, arc, box, disc, frame, line, poly, ring, turn, u)

HUES = dict(blue=.60, sky=.545, teal=.48, green=.39, amber=.095, orange=.055, red=.005, pink=.93, purple=.76, indigo=.67, lime=.25, slate=None)
SIZES = (16, 22, 24, 32, 48, 64, 128, 256)

# ------------------------------------------------------------- new drawings
MOUSE = frame(5.4, 1.8, 16.6, 20.2, 5.6) | line((11, 6), (11, 9))
TOUCHPAD = u(frame(2, 3.4, 20, 18.6, 3), line((3, 13.4), (19, 13.4), w=1.7), line((11, 13.4), (11, 17.8), w=1.7))
KEYBOARD = u(frame(1.4, 4.6, 20.6, 17.4, 3), *[disc(x, 8.9, 1.05) for x in (5.6, 9.2, 12.8, 16.4)], line((7, 13.3), (15, 13.3), w=1.9))
FINGER = u(line((9, 4.2), (9, 13), w=3.4), box(7.3, 9.6, 17.4, 18.6, 3.6), poly((3.4, 12.2), (5.2, 10.9), (9, 14), (9, 18.4), (7.6, 18.4)).buffer(.7), arc(9, 4.6, 4.6, 180, 360, w=1.5))
STYLUS = u(poly((3, 19), (4.4, 13.6), (14.6, 3.4), (18.6, 7.4), (8.4, 17.6), r=.5) - line((12.2, 5.8), (16.2, 9.8), w=1.2), line((12, 19), (19, 19), w=1.8))
BODY = u(disc(11, 4, 2.2), line((4.4, 8.4), (11, 9.2), (17.6, 8.4)), line((11, 9), (11, 13), w=3.6), line((10.4, 13), (7.4, 19.6)), line((11.6, 13), (14.6, 19.6)))
PICTURE = u(frame(1.8, 3, 20.2, 19, 3), disc(7.2, 8.2, 1.7), poly((4, 17), (9.2, 11.4), (12, 14.2), (14.8, 10.4), (18.4, 15), (18.4, 17), r=.5))
LETTERS = u(line((2, 17), (6.6, 5), (11.2, 17)), line((3.8, 13), (9.4, 13)), ring(15.9, 13.4, 2.9), line((19, 10), (19, 17)))
SPARK = poly(*[(11 + r * bs.math.cos(a), 11 + r * bs.math.sin(a)) for a, r in [(i * bs.math.pi / 4, (9.6, 3.1)[i % 2]) for i in range(8)]], r=.45)
SPARKS = u(affinity.translate(affinity.scale(SPARK, .78, .78), -2.2, 1.8), affinity.translate(affinity.scale(SPARK, .4, .4), 6.6, -6.2))
MOTION = u(disc(14.6, 11, 5.4), line((2, 6.8), (7.4, 6.8)), line((3.4, 11), (6.6, 11)), line((2, 15.2), (7.4, 15.2)))
STAR = poly(*[(11 + r * bs.math.cos(a), 11.8 + r * bs.math.sin(a)) for a, r in [(-bs.math.pi / 2 + i * bs.math.pi / 5, (9.8, 4.6)[i % 2]) for i in range(10)]], r=.6)
WINDOW = u(frame(1.8, 3, 20.2, 19, 3), box(2.6, 3.8, 19.4, 8.2) - disc(16.6, 6, .9) - disc(13.6, 6, .9))
WINDOWS = u(frame(7.4, 2, 20.4, 13, 2.6), frame(1.6, 7.6, 15, 20, 2.6), box(2.4, 8.4, 14.2, 11.4)) - (box(8.4, 4, 15, 7.2) - box(7.4, 2, 9.4, 13))
LAYERS = u(poly((11, 1.8), (20, 6.8), (11, 11.8), (2, 6.8), r=.5), line((3, 11.2), (11, 15.6), (19, 11.2)), line((3, 15.4), (11, 19.8), (19, 15.4)))
SEARCH = u(ring(9.4, 9.4, 5.9, w=2.2), line((14.2, 14.2), (19, 19), w=2.8))
CLOCK = u(ring(11, 11, 8.2), line((11, 6.4), (11, 11), (14.2, 13)))
RECENT = u(arc(11.4, 11, 7.8, -150, 150), poly((1.2, 5.4), (7.8, 6.2), (3, 11), r=.4), line((11.4, 6.8), (11.4, 11.2), (14.4, 13)))
CHAT = box(1.8, 3, 20.2, 15.6, 3.6).union(poly((5.4, 14), (11.6, 14), (5.4, 20.2), r=.4)) - u(*[disc(x, 9.3, 1.25) for x in (6.8, 11, 15.2)])
LANG = u(box(1.4, 2, 13, 13, 2.8) - u(line((4.3, 10.4), (7.2, 4.6), (10.1, 10.4), w=1.5), line((5.4, 8.6), (9, 8.6), w=1.4)), (frame(8.6, 8.6, 20.6, 20.2, 2.8) - box(0, 0, 14.3, 14.3, 2.8)),
         line((11.8, 16), (17.4, 16), w=1.5), line((14.6, 14.2), (14.6, 17.6), w=1.5))
SPELL = u(line((2.4, 12.6), (6.8, 3), (11.2, 12.6)), line((4, 9.4), (9.6, 9.4)), line((8.6, 16), (12.4, 19.4), (19.6, 10.6), w=2.3))
_moon = disc(8.6, 13, 7) - disc(12.6, 9.4, 6)
DAYNIGHT = u(_moon, disc(14.8, 7.2, 2.7), *[line((14.8 + 4.3 * bs.math.cos(a), 7.2 + 4.3 * bs.math.sin(a)), (14.8 + 5.4 * bs.math.cos(a), 7.2 + 5.4 * bs.math.sin(a)), w=1.6) for a in [i * bs.math.pi / 4 for i in range(-3, 3)]])
INFO = disc(11, 11, 9.4) - u(disc(11, 6.5, 1.35), line((11, 10.6), (11, 15.6), w=2.3))
LAPTOP = u(frame(3.4, 3, 18.6, 14.6, 2.2), box(1, 16.2, 21, 18.8, 1.3))
BOLT = poly((12.8, 1.2), (4, 12.6), (10, 12.6), (8.6, 20.8), (18, 8.8), (11.8, 8.8), r=.5)
ROCKET = affinity.rotate(u(poly((11, .8), (15, 6), (15, 14), (7, 14), (7, 6), r=.9) - disc(11, 7.4, 1.7), poly((6, 9.6), (6, 15.6), (2.8, 17), (2.8, 13.2), r=.4), poly((16, 9.6), (16, 15.6), (19.2, 17), (19.2, 13.2), r=.4), line((11, 16.4), (11, 20), w=2.4)), 45, origin=(11, 11))
CURSOR = poly((4.4, 1.6), (18.6, 11.4), (12, 12.6), (15.4, 19), (12.4, 20.6), (9, 14.2), (4.4, 18.6), r=.5)
CLICK = u(poly((8.6, 7.6), (20, 15.4), (14.9, 16.2), (17, 20), (14.8, 21), (12.8, 17.3), (9.2, 20.6), r=.5), *[line((7.4 + 3.4 * bs.math.cos(a), 6.6 + 3.4 * bs.math.sin(a)), (7.4 + 5.8 * bs.math.cos(a), 6.6 + 5.8 * bs.math.sin(a))) for a in [bs.math.radians(d) for d in (140, 188, 236, 284, 332)]])
COMMAND = u(frame(7, 7, 15, 15, .3, w=1.9), *[turn(ring(5, 5, 2.2, w=1.9) | line((7.2, 5), (7.95, 7.9), w=.1), a) for a in (0, 90, 180, 270)])
DROP = poly((11, 1), (16.9, 9), (17.6, 13.4), (11, 20.6), (4.4, 13.4), (5.1, 9), r=1.9) - arc(11, 13.2, 3.6, 20, 95, w=1.6)
GRID = u(*[box(x, y, x + 7.2, y + 7.2, 2.2) for x in (2.6, 12.2) for y in (2.6, 12.2)])
BRUSH = u(line((18.6, 3.4), (11.6, 11.2), w=3.3), poly((2.2, 19.8), (4.4, 12.6), (8.4, 11.2), (11.4, 14), (10.2, 18), r=.9))
PUZZLE = u(box(2.4, 7, 15.4, 20, 1.8), disc(8.9, 5.8, 2.7), disc(16.4, 13.5, 2.7)) - disc(3, 13.5, 2)
PRINTER = u(frame(6, 1.8, 16, 9, 1), box(1.8, 7.4, 20.2, 15.8, 2.4) - disc(16.8, 10.4, 1), frame(6, 12.4, 16, 20.4, 1)) - box(7.8, 14.2, 14.2, 18.6, .3)
SCANNER = u(box(1.8, 11, 20.2, 18.6, 2.4) - line((5, 14.8), (12, 14.8), w=1.6), line((3.4, 7.6), (18.6, 3.4)))
DRIVE = u(frame(2, 4, 20, 18, 3), line((3, 12), (19, 12), w=1.7), disc(15.8, 15, 1.1), line((6, 15), (10, 15), w=1.5))
DISKS = u(box(2.6, 2.4, 19.4, 8.6, 2), box(2.6, 9.9, 19.4, 16.1, 2), ) - u(disc(15.8, 5.5, 1.1), disc(15.8, 13, 1.1)) | line((4.4, 19.2), (17.6, 19.2), w=1.9)
CLOUD = u(disc(7, 13, 4.6), disc(12.2, 9.4, 5.6), disc(16.4, 13.4, 4.2), box(7, 12, 16.4, 17.6))
CLOUDSUN = u(affinity.translate(affinity.scale(CLOUD, .86, .86), -1.4, 2.6), (u(disc(15.2, 6.6, 3.2), *[line((15.2 + 4.9 * bs.math.cos(a), 6.6 + 4.9 * bs.math.sin(a)), (15.2 + 5.9 * bs.math.cos(a), 6.6 + 5.9 * bs.math.sin(a)), w=1.6) for a in [i * bs.math.pi / 4 for i in range(8)]])
             - affinity.translate(affinity.scale(CLOUD, .86, .86), -1.4, 2.6).buffer(1.3)))
KEY = u(ring(7, 15, 3.9, w=2.4), line((9.8, 12.2), (18.4, 3.6), w=2.4), line((15, 7), (18, 10), w=2.2))
WALLET = u(box(2, 5, 20, 19, 2.8), poly((4, 5.4), (15.6, 1.8), (16.6, 5.4), r=.4)) - box(13.2, 9.8, 21, 14.2, 1.6) | disc(16.4, 12, 1.15)
TRASH = u(line((3.4, 5.6), (18.6, 5.6), w=2), line((8.6, 3), (13.4, 3), w=2), poly((4.8, 8), (17.2, 8), (16.1, 20.4), (5.9, 20.4), r=.9) - line((9, 11), (9.2, 17.2), w=1.5) - line((13, 11), (12.8, 17.2), w=1.5))
PIE = u(disc(10.2, 11.8, 8.4) - poly((10.2, 11.8), (10.2, -4), (30, -4), (30, 11.8)), disc(12.2, 9.8, 8.2).intersection(box(12.2, 0, 22, 9.8)))
EDGES = u(CORNERS, box(8, 8, 14, 14, 1.8))
TABS = u(frame(1.8, 6.4, 15, 19.6, 2.6), line((7.4, 2.8), (17, 2.8), (19.2, 5), (19.2, 14), w=2))
GRID4 = u(frame(1.8, 3.4, 20.2, 18.6, 2.8), line((11, 4), (11, 18), w=1.7), line((2.6, 11), (19.4, 11), w=1.7)) | box(2.6, 4.2, 11, 11)
TERMINAL = u(frame(1.6, 3, 20.4, 19, 3), line((5.8, 8), (9, 11), (5.8, 14), w=1.9), line((11.4, 14.2), (15.8, 14.2), w=1.9))
ENVELOPE = frame(1.6, 4, 20.4, 18, 2.8) | line((3, 6), (11, 12.4), (19, 6), w=1.9)
NOTE = u(line((8, 16.4), (8, 4.4), (17.4, 2.6), (17.4, 14.4)), disc(5.8, 16.6, 3), disc(15.2, 14.6, 3), poly((8, 4), (17.4, 2.2), (17.4, 6.4), (8, 8.2)))
PHONE = frame(5.4, 1.4, 16.6, 20.6, 3) | line((9.8, 17), (12.2, 17), w=1.6)
ACCOUNTS = u(CLOUD) - u(disc(11.6, 9.7, 2), box(7.9, 12.9, 15.3, 15.6, 1.3))
TAPS = u(disc(11, 11, 2.6), ring(11, 11, 5.6, w=1.8), ring(11, 11, 9, w=1.5))
LOCKSCREEN = u(frame(1.8, 2.6, 20.2, 16, 2.8), box(7.6, 8.6, 14.4, 13.2, 1), arc(11, 8.6, 2, 180, 360, w=1.4), box(6.4, 17.6, 15.6, 19.5, .9))
CAL = u(frame(2, 3.6, 20, 20, 3), box(3, 4.4, 19, 9), line((7, 1.8), (7, 5)), line((15, 1.8), (15, 5))) | u(disc(7.4, 13.4, 1.2), disc(11, 13.4, 1.2), disc(14.6, 13.4, 1.2))
MAGIC = u(line((3.6, 18.4), (13, 9), w=2.8), affinity.translate(affinity.scale(SPARK, .46, .46), 5, -5), affinity.translate(affinity.scale(SPARK, .24, .24), 7.4, 2.2), affinity.translate(affinity.scale(SPARK, .24, .24), -3.4, -6.2))

# a few CachyOS apps
def letter(*lines):
    return u(*[line(*l, w=2.7) for l in lines])


L_A = letter(((4.4, 19), (11, 3), (17.6, 19)), ((7, 13.6), (15, 13.6)))
L_D = u(box(4.2, 2.2, 11, 19.8, 1), disc(9.6, 11, 8.8) - box(-5, 0, 9.6, 22)) - u(box(7, 5, 9.8, 17), disc(9.6, 11, 6) - box(-5, 0, 9.6, 22))
L_L = letter(((6, 3.4), (6, 18.6), (16.4, 18.6)))
L_B = u(box(4.4, 2.2, 7.2, 19.8, 1), (frame(4.4, 2.2, 15.6, 12.2, 4.4, w=2.7) - box(4.4, 3, 7, 11)), frame(4.4, 9.6, 17.4, 19.8, 4.8, w=2.7)) - box(7.2, 5, 9, 9.4) - box(7.2, 12.4, 9, 17)
CMAKE = poly((11, 1.6), (20.6, 19.4), (1.4, 19.4), r=.7) - u(line((11, 0), (13.2, 14.4), w=1.4), line((0, 20), (13.2, 14.4), w=1.4), line((13.2, 14.4), (22, 20), w=1.4))
CUBE = u(poly((11, 1.6), (18.6, 5.9), (11, 10.2), (3.4, 5.9), r=.4), poly((2.6, 7.4), (10.2, 11.6), (10.2, 20.2), (2.6, 15.9), r=.4), poly((19.4, 7.4), (11.8, 11.6), (11.8, 20.2), (19.4, 15.9), r=.4))
L_V = letter(((4, 3.6), (11, 18.6), (18, 3.6)))
LIME = u(ring(11, 11, 8.9, w=1.8), *[turn(poly((11, 9.3), (13.9, 4.7), (11, 3.9), (8.1, 4.7), r=.6), a) for a in range(0, 360, 60)])
HARDWARE = u(box(7.2, 1.6, 14.8, 7.2, 1.5), *[box(x, 14.6, x + 5.2, 20.2, 1.4) for x in (1.2, 8.4, 15.6)], line((11, 7), (11, 15), w=1.7), line((3.8, 15), (3.8, 10.9), (18.2, 10.9), (18.2, 15), w=1.7))

bs.names()
I = bs.ICONS
WIFI = I["network-wireless"]
GLOBE = bs.GLOBE

# ------------------------------------------------- name: (drawing, color)
SET = {}


def put(shape, hue, *names):
    for n in names:
        SET[n] = (shape if isinstance(shape, Icon) else Icon(shape), hue)


P, S, N = "preferences-desktop-", "preferences-system-", "preferences-system-network-"
put(CLICK, "amber", "preferences-desktop", "preferences", P + "plasma")
put(MOUSE, "slate", P + "mouse", "input-mouse", P + "peripherals")
put(TOUCHPAD, "slate", P + "touchpad", "input-touchpad")
put(KEYBOARD, "indigo", P + "keyboard", "input-keyboard", "input-keyboard-virtual")
put(COMMAND, "indigo", P + "keyboard-shortcut", "preferences-web-browser-shortcuts")
put(FINGER, "purple", P + "touchscreen", "input-touchscreen")
put(TAPS, "purple", P + "gestures-touch")
put(STYLUS, "purple", P + "tablet", "input-tablet")
put(GAMEPAD, "purple", P + "gaming", "input-gaming", "input-gamepad")
put(u(SPEAKER, *WAVES[:2]), "pink", P + "sound", "preferences-sound", "audio-card")
put(NOTE, "pink", P + "multimedia", "emblem-music-symbolic")
put(DISPLAY, "blue", P + "display", P + "display-randr", "video-display")
put(SUN, "amber", P + "display-color")
put(BODY, "blue", P + "accessibility", "kaccess")
put(RUNE, "blue", S + "bluetooth", "preferences-bluetooth")
put(DRIVE, "slate", S + "disks", "drive-multidisk")
put(USB, "slate", "drive-removable-media-usb-pendrive")
put(WIFI, "sky", S + "network", N + "connection", "network-card")
put(GLOBE, "sky", N + "proxy", "preferences-web-browser-ssl", N + "server-web")
put(ACCOUNTS, "sky", "preferences-online-accounts", "preferences-web-browser-identification")
put(TREE, "sky", N + "sharing", N + "share", N + "share-windows", N + "ethernet", N + "remote", "preferences-system-sharing")
put(SHIELD, "green", "preferences-security", "preferences-security-firewall", S + "firewall", N + "firewall", N + "vpn", "preferences-security-apparmor")
put(PICTURE, "teal", P + "wallpaper")
put(BRUSH, "pink", P + "theme-global", P + "theme", P + "plasma-theme")
put(DROP, "pink", P + "color", "preferences-color")
put(WINDOW, "blue", P + "theme-applications", P + "theme-windowdecorations", "preferences-gtk-config", "kde-gtk-config", "gtkconfig")
put(GRID, "orange", P + "icons")
put(CURSOR, "slate", P + "cursors")
put(LETTERS, "red", P + "font", P + "font-installer")
put(MOTION, "purple", P + "animations", P + "launch-feedback")
put(MAGIC, "purple", P + "effects", S + "windows-effect")
put(ROCKET, "orange", S + "splash", S + "startup")
put(STAR, "amber", P + "default-applications")
put(PAGE, "blue", P + "filetype-association", "preferences-document")
put(BELL, "amber", P + "notification-bell", P + "notification")
put(WINDOWS, "blue", S + "windows", S + "windows-actions", S + "windows-behavior", S + "windows-move", "kwin")
put(EDGES, "blue", P + "gestures-screenedges")
put(TABS, "blue", S + "tabbox", "preferences-tabs")
put(GRID4, "blue", P + "virtual")
put(LAYERS, "teal", P + "activities")
put(SEARCH, "orange", P + "search", P + "baloo", S + "search", "plasma-search", "krunner")
put(CHAT, "green", P + "feedback")
put(LANG, "sky", P + "locale")
put(SPELL, "green", "tools-check-spelling")
put(CLOCK, "red", S + "time")
put(DAYNIGHT, "indigo", "lighttable")
put(MOON, "indigo", "redshift-status-on")
put(INFO, "blue", "hwinfo", "ktip", "kinfocenter", "org.kde.kinfocenter")
put(BOLT, "green", S + "power-management", S + "power")
put(BOLT, "sky", P + "thunderbolt")
put(USERS, "teal", S + "users")
put(PERSON(11, 6.4, 1.25), "teal", P + "user", S + "login")
put(KEY, "amber", P + "user-password", P + "cryptography", "preferences-security-kerberos", S + "user-sudo")
put(WALLET, "green", "kwalletmanager", "kwalletmanager5", "kwalletmanager6", "org.kde.kwalletmanager", "kwalletd")
put(ROCKET, "orange", "system-run")
put(PUZZLE, "teal", S + "session-services", S + "services", "preferences-plugin", "kded5")
put(LOCKSCREEN, "red", P + "screensaver")
put(PRINTER, "slate", "preferences-devices-printer", "printer")
put(SCANNER, "slate", "preferences-devices-scanner")
put(CHIP, "slate", "preferences-devices-cpu", "cpu", "memory")
put(PHONE, "green", "smartphone", "preferences-kde-connect")
put(TERMINAL, "slate", S + "linux", "preferences-log")
put(WRENCH, "slate", "preferences-other", S + "performance")
put(WINDOW, "slate", "xorg", "wayland")
put(GAMEPAD, "purple", "input-joystick")
put(SPARKS, "amber", P + "emoticons")
put(SHIELD, "teal", S + "backup")

put(CMAKE, "blue", "CMakeSetup", "cmake-gui", "cmake")
put(HARDWARE, "teal", "hwloc", "lstopo")
put(LIME, "lime", "limine")
put(RECENT, "lime", "LimineSnapperSync", "limine-snapper-sync", "limine-snapper-restore")
QT = lambda n: (n, f"{n}-qt5", f"{n}-qt6", f"{n}5", f"{n}6", f"{n}-qt", f"qt5-{n}", f"qt6-{n}", f"qt-{n}", f"QtProject-{n}", f"org.qt-project.{n}")
put(L_A, "green", *QT("assistant"))
put(L_D, "green", *QT("designer"))
put(L_L, "green", *QT("linguist"))
put(L_B, "green", *QT("qdbusviewer"))
put(L_V, "red", "vulkan", "vulkanCapsViewer", "vulkancapsviewer", "vulkan-caps-viewer", "de.saschawillems.vulkanCapsViewer")
put(CUBE, "red", "vkcube", "vkcubepp", "vkcube-wayland", "vulkan-cube", "vulkan-tools")
put(VIDEO, "green", "qv4l2", "qvidcap")
put(SEARCH, "sky", "avahi-discover", "bssh", "bvnc")

# The tray: same drawings as the plain icons, one color for each kind.
PLAIN = list(I)
for pattern, hue in (("audio-volume", "pink"), ("network-bluetooth", "blue"), ("preferences-system-bluetooth", "blue"), ("network-wireless", "sky"), ("network-wired", "sky"), ("network-vpn", "green"),
                     ("network-flightmode", "sky"), ("network-mobile", "sky"), ("network-", "sky"), ("battery", "green"), ("brightness", "amber"), ("high-brightness", "amber"), ("video-display-brightness", "amber"),
                     ("redshift", "indigo"), ("notification", "amber"), ("klipper", "orange"), ("device-notifier", "slate"), ("cachy-update", "teal"), ("arch-update", "teal")):
    for n in PLAIN:
        if n.startswith(pattern) and n not in SET and not n.startswith(("network-connect", "network-disconnect", "battery-profile")):
            SET[n] = (I[n], hue)
put(PIE, "teal", "disk-quota", "disk-quota-low")
put(PIE, "amber", "disk-quota-high")
put(PIE, "red", "disk-quota-critical")
put(CLOUDSUN, "sky", "weather-none-available", "weather-few-clouds", "weather-clouds")
put(KEYBOARD, "indigo", "input-keyboard-virtual-on", "input-keyboard-virtual-off")
put(CAMERA, "red", "camera-indicator")


# Weather, for the one-color names the taskbar asks for
_up = affinity.translate(CLOUD, 0, -2.4)
RAIN = u(_up, *[line((x, 17.2), (x - 1.3, 20.4), w=1.8) for x in (7, 11.4, 15.8)])
SNOW = u(_up, *[disc(x, 18.9, 1.35) for x in (6.4, 11, 15.6)])
STORM = u(_up - affinity.translate(affinity.scale(BOLT, .62, .62), .4, 5).buffer(1.2), affinity.translate(affinity.scale(BOLT, .62, .62), .4, 5))
FOG = u(affinity.translate(CLOUD, 0, -3.6), line((3.4, 16.8), (18.6, 16.8), w=1.8), line((5.8, 20), (16.2, 20), w=1.8))
WEATHER = dict(clear=(SUN, "amber"), **{"clear-night": (MOON, "indigo"), "few-clouds": (CLOUDSUN, "sky"), "few-clouds-night": (CLOUD, "indigo"), "none-available": (CLOUDSUN, "sky")},
               clouds=(CLOUD, "sky"), overcast=(CLOUD, "slate"), mist=(FOG, "slate"), fog=(FOG, "slate"), showers=(RAIN, "blue"), snow=(SNOW, "sky"), storm=(STORM, "purple"),
               hail=(SNOW, "slate"), **{"many-clouds": (CLOUD, "slate"), "clouds-night": (CLOUD, "indigo"), "showers-scattered": (RAIN, "blue"), "showers-day": (RAIN, "blue"), "showers-night": (RAIN, "indigo"),
               "snow-scattered": (SNOW, "sky"), "snow-rain": (SNOW, "blue"), "freezing-rain": (SNOW, "blue"), "storm-day": (STORM, "purple"), "storm-night": (STORM, "indigo")})
for n, (s, hue) in WEATHER.items():
    put(s, hue, f"weather-{n}-symbolic")
put(TRASH, "slate", "user-trash-symbolic", "user-trash-full-symbolic")
put(NOTE, "pink", *[f"media-playback-{n}-symbolic" for n in ("playing", "paused", "stopped")])
put(PHONE, "green", "kdeconnect-tray", "kdeconnect-tray-symbolic", "kdeconnect-symbolic")
put(CAMERA, "red", "camera-on-symbolic", "camera-ready-symbolic", "camera-off-symbolic")
put(KEYBOARD, "indigo", "input-keyboard-symbolic")
put(PRINTER, "slate", "printer-symbolic")
# KDE's taskbar asks for "name-symbolic", so those are colored as well. The Ember
# widgets that need the one-color drawing use "ember-name" from build_system.py.
MONO = ["audio-volume-high", "audio-volume-muted", "battery-profile-powersave", "brightness-high", "network-bluetooth", "network-flightmode-on", "network-wireless",
        "notifications-disabled", "redshift-status-on"]
for n in list(SET):
    if not n.endswith("-symbolic") and n.startswith(("audio-volume", "network-", "battery", "brightness", "video-display-brightness", "redshift", "notification", "klipper", "device-notifier", "disk-quota",
                                                     "input-keyboard-virtual", "preferences-desktop-display-randr")) and not n.startswith("network-card"):
        SET.setdefault(n + "-symbolic", SET[n])

# ----------------------------------------------------------------- drawing
def tone(h, l, s):
    if h is None:
        h, s = .61, s * .22
    return "#%02x%02x%02x" % tuple(round(255 * v) for v in colorsys.hls_to_rgb(h, l, s))


def draw(name):
    icon, color = SET[name]
    h = HUES[color]
    def one(size):
        dark = build.DARK
        tile = (tone(h, .27, .50), tone(h, .135, .50)) if dark else ((tone(h, .48, .70), tone(h, .335, .72)) if color in ("green", "teal", "lime") else (tone(h, .54, .76), tone(h, .40, .76)) if color in ("sky", "amber") else (tone(h, .60, .78), tone(h, .45, .74)))
        g = build.grad("g", "#ffffff", tone(h, .70, .95 if h is not None else .6)) if dark else build.grad("g", "#ffffff", tone(h, .94, .9))
        # size of the symbol on the tile
        k = size * (.66 if size == 16 else .60 if size < 32 else .565) / 22
        mid = 128 if size >= 32 else size / 2
        if size >= 32:
            k = 256 * .565 / 22
        body = "".join(f'<path fill="{"url(#g)" if c == "Text" else {"NegativeText": "#ff5d55", "NeutralText": "#ffb02e", "PositiveText": "#4fd67a"}.get(c, "#ffb02e")}" opacity="{o}" fill-rule="evenodd" d="{bs_path(s)}"/>'
                       for s, o, c in icon.layers)
        cy = 125.5 if size >= 32 else mid
        art = f'<g transform="translate({mid} {cy}) scale({k:.4f}) translate(-11 -11)">{body}</g>'
        if size >= 32:
            return build.large(tile, f'<g filter="url(#lift)">{art}</g>', g)
        return build.small(size, tile, art, g)
    return one


def bs_path(s):
    out = ""
    for p in (s.geoms if hasattr(s, "geoms") else [s]):
        if p.geom_type != "Polygon":
            continue
        for r in [p.exterior, *p.interiors]:
            out += "M" + "L".join(f"{x:.2f} {y:.2f}" for x, y in r.simplify(.01).coords[:-1]) + "Z"
    return out


def write(theme):
    """Same drawing twice: the second name is a link."""
    for size in SIZES:
        d, first, jobs = theme / f"{size}x{size}" / "apps", {}, []
        for name in SET:
            text, file = draw(name)(size), d / f"{name}.png"
            if file.is_symlink() or file.exists():
                file.unlink()
            if text in first:
                os.symlink(first[text], file)
            else:
                first[text] = file.name
                jobs.append((text, file))
        def run(job):
            subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), "-o", str(job[1])], input=job[0].encode(), check=True)
        with ThreadPoolExecutor(os.cpu_count()) as pool:
            list(pool.map(run, jobs))


if __name__ == "__main__":
    write(build.THEME)
    print(f"drew {len(SET)} tiles")
