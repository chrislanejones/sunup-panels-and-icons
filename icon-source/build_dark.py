#!/usr/bin/env python3
"""Makes the dark mode icons in icons/Ember-Icons-Dark.

    python3 icon-source/build_dark.py

Needs Python packages pillow and numpy, and rsvg-convert. Run it after build.py.

The artwork of each app icon is kept and its bright tile becomes a dark one with
a hint of the same color. Names, links and everything not drawn here come from
Ember-Icons.
"""
import colorsys
import os
import shutil
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

import build
import tiles

ROOT = Path(__file__).resolve().parent.parent / "icons"
LIGHT, DARK = ROOT / "Ember-Icons", ROOT / "Ember-Icons-Dark"
SIZES = (16, 22, 24, 32, 48, 64, 128, 256)

# Already a dark screen in a colored frame, or not on a tile at all.
KEEP = {"Alacritty", "btop", "foot", "com.mitchellh.ghostty", "kitty", "nvim", "tabby", "utilities-terminal", "htop", "vim",
        "org.wezfurlong.wezterm", "dev.warp.Warp", "yakuake", "darktable", "obs", "mixxx", "ardour", "cursor", "filelight",
        "jetbrains-toolbox", "io.github.benjamimgois.goverlay", "sublime-text", "kwave", "accessories-calculator", "kclock", "k3b",
        "spectacle", "virt-manager", "kdenlive", "kstars", "ghostwriter", "visual-studio-code", "firefox", "blender"}
# Dark artwork that would vanish on a dark tile: turn its blacks light.
FLIP = {"inkscape", "org.pulseaudio.pavucontrol", "labplot2", "kmines", "org.rncbc.qpwgraph"}
# White details inside the artwork that must not be mistaken for the white tile.
INSIDE = {"falkon", "web-browser", "brave-browser", "hwinfo", "org.kde.plasma-systemmonitor", "cockos-reaper"}
# Gray artwork on a pale tile: keep the grays.
GRAY = {"zen-browser"}


def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def tile_colors(px, s):
    """The tile's top-to-bottom gradient, read from its left and right edges."""
    ys = np.arange(round(s * .3), round(s * .7))
    a, b = max(1, round(s * .065)), max(2, round(s * .085))
    both = np.concatenate([px[ys, a:b + 1], px[ys, s - b - 1:s - a]], axis=1)
    row = np.median(both[..., :3], axis=1)
    yy = np.arange(s)
    return np.clip(np.stack([np.polyval(np.polyfit(ys, row[:, c], 1), yy) for c in range(3)], 1), 0, 1)


def dark_tile(bg, s):
    mid = bg[s // 2]
    h, l, sat = colorsys.rgb_to_hls(*mid)
    chroma = mid.max() - mid.min()
    tint = min(1, chroma / .45)
    sat = .10 + .42 * tint
    if tint < .25:
        h = .62            # white tiles turn into plain charcoal
    top, bottom = (np.array(colorsys.hls_to_rgb(h, v, sat)) for v in (.25, .125))
    t = np.linspace(0, 1, s)[:, None]
    return top * (1 - t) + bottom * t


def darken(im, name):
    px = np.asarray(im.convert("RGBA")).astype(float) / 255
    s = px.shape[0]
    rgb, alpha = px[..., :3], px[..., 3:]
    bg = tile_colors(px, s)[:, None, :]
    new = dark_tile(bg[:, 0], s)[:, None, :]
    # how much of each pixel is artwork: 0 tile, 1 artwork. Shadows count as tile.
    k = np.clip((rgb * bg).sum(-1, keepdims=True) / (bg * bg).sum(-1, keepdims=True), 0, 1)
    off_shadow = np.linalg.norm(rgb - k * bg, axis=-1, keepdims=True)
    art = smooth(off_shadow, .035, .20)
    # darker than any shadow would be: black artwork
    art = np.maximum(art, smooth(1 - k, .42, .62))
    if name in GRAY:
        art = np.maximum(art, smooth(1 - k, .12, .3))
    if name in INSIDE:
        open_ = Image.fromarray((art[..., 0] < .5).astype("uint8") * 255).convert("L")
        ImageDraw.floodfill(open_, (s // 2, max(2, round(s * .07))), 128)
        ImageDraw.floodfill(open_, (round(s * .08), s // 2), 128)
        art = np.maximum(art, (np.asarray(open_) == 255)[..., None])
    out = rgb * art + new * k * (1 - art)
    if name in FLIP:
        v, c = rgb.max(-1, keepdims=True), np.ptp(rgb, axis=-1, keepdims=True)
        black = smooth(1 - v, .35, .6) * (1 - smooth(c, .15, .3))
        out = out * (1 - black) + (1 - .62 * rgb) * black
    # the rim: a soft light edge on top, like the light icons have
    yy, xx = np.mgrid[0:s, 0:s] + .5
    d = ((np.abs(xx / s * 256 - 128) / 119) ** 4.85 + (np.abs(yy / s * 256 - 125.5) / 119) ** 4.85) ** (1 / 4.85)
    rim = (smooth(d, .955, .975) if s > 32 else smooth(d, 1 - 2.6 / s, 1 - 1.2 / s))[..., None]
    glow = (.30 * (1 - smooth(yy / s, .05, .6)) + .05)[..., None]
    edge = new * (1 - glow) + glow
    out = out * (1 - rim) + edge * rim
    # outside the tile is only its shadow
    inside = 1 - smooth(d, 1.0, 1.03 if s > 32 else 1 + 1.5 / s)[..., None]
    out = out * inside + np.zeros(3) * (1 - inside) if s > 32 else out
    return Image.fromarray((np.concatenate([np.clip(out, 0, 1), alpha], -1) * 255 + .5).astype("uint8"), "RGBA")


def settings(size):
    """System Settings, redrawn: its pale sliders do not survive on a dark tile."""
    tile = ("#434750", "#1f2127")
    def sliders(xs, top, bottom, knobs, w, r):
        out = ""
        for x, k in zip(xs, knobs):
            out += (f'<path d="M{x} {top}V{bottom}" stroke="#767c89" stroke-width="{w}" stroke-linecap="round"/>'
                    f'<path d="M{x} {k}V{bottom}" stroke="#f5a12e" stroke-width="{w}" stroke-linecap="round"/>'
                    f'<rect x="{x - r}" y="{k - r * .72}" width="{2 * r}" height="{r * 1.44}" rx="{r * .45}" fill="url(#w)"/>')
        return out
    w = build.grad("w", "#ffffff", "#cfd4dd")
    if size >= 32:
        return build.large(tile, f'<g filter="url(#lift)">{sliders((70, 128, 186), 56, 196, (150, 84, 122), 13, 23)}</g>', w)
    xs, top, bottom, knobs, lw, r = {16: ((4, 8, 12), 3.5, 12.5, (9.5, 5, 8), 1.2, 1.6), 22: ((6, 11, 16), 5, 17, (13, 7.5, 11), 1.6, 2.1),
                                     24: ((6, 12, 18), 5, 19, (15, 8, 12), 1.8, 2.5)}[size]
    return build.small(size, tile, sliders(xs, top, bottom, knobs, lw, r), w)


def main():
    shutil.rmtree(DARK, ignore_errors=True)
    dirs, made = [], {}
    for s in SIZES:
        src, dst = LIGHT / f"{s}x{s}" / "apps", DARK / f"{s}x{s}" / "apps"
        dst.mkdir(parents=True)
        dirs.append(f"{s}x{s}/apps")
        for f in sorted(src.iterdir()):
            if f.stem in tiles.SET:
                continue   # drawn below
            if f.is_symlink():
                (dst / f.name).symlink_to(os.readlink(f))
            elif f.stem in KEEP or f.stem.startswith("osd-"):
                (dst / f.name).symlink_to(f"../../../Ember-Icons/{s}x{s}/apps/{f.name}")
            elif f.stem not in build.ICONS and f.stem != "systemsettings":
                if s < 48:   # the edges of tiny tiles are too blurry to recolor, so shrink the big one
                    big = (LIGHT / "256x256" / "apps" / f.name)
                    if big.exists():
                        (made.get(f.stem) or made.setdefault(f.stem, darken(Image.open(big), f.stem))).resize((s, s), Image.LANCZOS).save(dst / f.name, optimize=True)
                        continue
                darken(Image.open(f), f.stem).save(dst / f.name, optimize=True)
    build.DARK = True
    build.ICONS["systemsettings"] = settings
    build.write(DARK, [n for n in build.ICONS if n not in KEEP])
    tiles.write(DARK)
    # KDE looks for "name" here before it looks for "name-symbolic" in Ember-Icons, so
    # point to the one-color drawings of everything that also has a colored one.
    for s in (16, 22, 24, 32):
        src = LIGHT / "system" / str(s)
        for f in sorted(src.glob("*-symbolic.svg")):
            if (DARK / f"{s}x{s}" / "apps" / f"{f.stem[:-9]}.png").exists():
                (DARK / f"{s}x{s}" / "apps" / f.name).symlink_to(f"../../../Ember-Icons/system/{s}/{f.name}")
    index = ["[Icon Theme]", "Name=Ember Icons Dark", "Comment=Ember app icons on dark tiles", "FollowsColorScheme=true",
             "Inherits=Ember-Icons,breeze-dark,breeze,hicolor", "Directories=" + ",".join(dirs)]
    for s, d in zip(SIZES, dirs):
        kind = "Type=Scalable\nMinSize=128\nMaxSize=512" if s == 256 else "Type=Threshold\nThreshold=2"
        index.append(f"\n[{d}]\nSize={s}\nContext=Applications\n{kind}")
    (DARK / "index.theme").write_text("\n".join(index) + "\n")
    print("done")


if __name__ == "__main__":
    main()
