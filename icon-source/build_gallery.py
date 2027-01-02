#!/usr/bin/env python3
"""Makes the icon pictures in docs/images. Needs the Python package PySide6.

    python3 icon-source/build_gallery.py
"""
import os
import re
import sys
from pathlib import Path

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
from PySide6.QtCore import QByteArray, QRectF, Qt
from PySide6.QtGui import QColor, QFont, QGuiApplication, QImage, QPainter
from PySide6.QtSvg import QSvgRenderer

ROOT = Path(__file__).resolve().parent.parent
THEME, OUT = ROOT / "icons" / "Ember-Icons", ROOT / "docs" / "images"
DARK, LIGHT = ("#1c1e23", "#f2f3f5"), ("#f5f6f8", "#1f2125")
app = QGuiApplication([])
sys.path.insert(0, str(ROOT / "icon-source"))
from tiles import SET


def canvas(w, h, bg):
    im = QImage(w, h, QImage.Format_RGB32)
    im.fill(QColor(bg))
    p = QPainter(im)
    p.setRenderHints(QPainter.Antialiasing | QPainter.SmoothPixmapTransform)
    return im, p


def text(p, x, y, w, s, color, px=18, bold=False, align=Qt.AlignHCenter):
    f = QFont("Inter")
    f.setPixelSize(px)
    f.setBold(bold)
    p.setFont(f)
    p.setPen(QColor(color))
    p.drawText(QRectF(x, y, w, px * 2.6), align | Qt.AlignTop | Qt.TextWordWrap, s)


def symbol(p, name, x, y, size, color):
    files = [THEME / "system" / "22" / f"{n}.svg" for n in (f"ember-{name}", name, f"{name}-symbolic")]
    svg = next(f for f in files if f.exists()).read_text().replace("#232629", color)
    QSvgRenderer(QByteArray(svg.encode())).render(p, QRectF(x, y, size, size))


def pictures(folder, out, cols, size=84, skip=r"^osd-", theme=THEME, mode=DARK):
    files = [f for f in sorted((THEME / "128x128" / folder).glob("*.png"), key=lambda f: f.name.lower())
             if not f.is_symlink() and not re.search(skip, f.name) and (f.stem not in SET or f.stem in NEW_APPS)]
    files = list({f.read_bytes(): f for f in reversed(files)}.values())[::-1]   # each drawing once
    cell, rows = size + 32, -(-len(files) // cols)
    im, p = canvas(cols * cell + 32, rows * cell + 32, mode[0])
    for i, f in enumerate(files):
        f = theme / f.relative_to(THEME)
        p.drawImage(QRectF(32 + i % cols * cell, 32 + i // cols * cell, size, size), QImage(str(f)))
    p.end()
    im.save(str(OUT / out))
    print(out, len(files))


SYSTEM = [
    ("Wi-Fi", "network-wireless"), ("Bluetooth", "network-bluetooth"), ("Airplane mode", "network-flightmode-on"),
    
    ("Volume", "audio-volume-high"), ("Muted", "audio-volume-muted"), ("Microphone", "audio-input-microphone"), ("Mic muted", "microphone-sensitivity-muted"),
    ("Headphones", "audio-headphones"), ("Brightness", "brightness-high"), ("Night light", "redshift-status-on"), ("Power saver", "battery-profile-powersave"),
    ("Do not disturb", "notifications-disabled"),
    ("Power off", "system-shutdown"), ("Restart", "system-reboot"), ("Sleep", "system-suspend"), ("Hibernate", "system-hibernate"),
    ("Lock", "system-lock-screen"), ("Log out", "system-log-out"), ("Switch user", "system-switch-user"), ("Settings", "configure"),
    ("Screenshot", "camera-photo"), ("Camera", "camera-on"), ("Show desktop", "user-desktop-symbolic"), ("Full screen", "view-fullscreen"),
    ("Minimize", "window-minimize"), ("Maximize", "window-maximize"), ("Restore", "window-restore"), ("Close", "window-close"),
    ("Clipboard", "edit-paste"), ("Tray arrow", "arrow-up"), ("Play", "media-playback-start"), ("Next", "media-skip-forward"),
]


def system(mode, out):
    cols, cw, ch = 8, 190, 150
    im, p = canvas(cols * cw, -(-len(SYSTEM) // cols) * ch + 30, mode[0])
    for i, (label, name) in enumerate(SYSTEM):
        x, y = i % cols * cw, i // cols * ch + 32
        symbol(p, name, x + cw / 2 - 30, y, 60, mode[1])
        text(p, x, y + 76, cw, label, mode[1])
    p.end()
    im.save(str(OUT / out))


TRAY = ["network-wireless", "network-bluetooth", "audio-volume-high", "battery-080", "brightness-high", "notifications", "klipper", "device-notifier",
        "disk-quota", "cachy-update", "weather-none-available", "user-trash-symbolic"]
NEW_APPS = ["CMakeSetup", "hwloc", "limine", "LimineSnapperSync", "assistant", "designer", "linguist", "qdbusviewer", "vulkan", "vkcube", "qv4l2", "avahi-discover"]


def tiles(mode, out, theme):
    seen, names = set(), []
    for name in [n for n in SET if n.startswith("preferences-") and not n.endswith("-symbolic")] + TRAY:   # each drawing once
        look = (THEME / "64x64" / "apps" / f"{name}.png").read_bytes()
        if look not in seen:
            seen.add(look)
            names.append(name)
    cols, cell = 12, 116
    im, p = canvas(cols * cell + 32, -(-len(names) // cols) * cell + 32, mode[0])
    for i, name in enumerate(names):
        p.drawImage(QRectF(32 + i % cols * cell, 32 + i // cols * cell, 84, 84), QImage(str(theme / "128x128" / "apps" / f"{name}.png")))
    p.end()
    im.save(str(OUT / out))
    print(out, len(names))


def sizes():
    apps = ["firefox", "google-chrome", "chromium", "vlc", "blender", "spotify", "steam", "telegram", "discord"]
    im, p = canvas(1520, 560, DARK[0])
    y = 30
    for label, px, show in (("256 px", 256, 128), ("48 px", 48, 96), ("24 px", 24, 96), ("16 px", 16, 96)):
        text(p, 24, y + show / 2 - 12, 120, label, DARK[1], 22, align=Qt.AlignLeft)
        p.setRenderHint(QPainter.SmoothPixmapTransform, px == 256)   # small ones: show the real pixels
        for i, a in enumerate(apps):
            p.drawImage(QRectF(150 + i * 150 + (128 - show) / 2, y, show, show), QImage(str(ROOT / "icons" / "Ember-Icons-Dark" / f"{px}x{px}" / "apps" / f"{a}.png")))
        y += show + 26
    p.end()
    im.save(str(OUT / "app-icon-sizes.png"))


OUT.mkdir(parents=True, exist_ok=True)
tiles(DARK, "settings-icons-dark.png", ROOT / "icons" / "Ember-Icons-Dark")
tiles(LIGHT, "settings-icons-light.png", THEME)
pictures("apps", "app-icons-dark.png", 14, theme=ROOT / "icons" / "Ember-Icons-Dark")
pictures("apps", "app-icons-light.png", 14, mode=LIGHT)
pictures("places", "folders.png", 14)
pictures("mimetypes", "file-types.png", 14)
system(DARK, "system-icons-dark.png")
system(LIGHT, "system-icons-light.png")
sizes()
