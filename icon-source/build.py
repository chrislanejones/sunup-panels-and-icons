#!/usr/bin/env python3
"""Draws the Ember brand icons and writes every PNG size.

    python3 icon-source/build.py            # all of them
    python3 icon-source/build.py firefox    # just one

Needs rsvg-convert (package: librsvg / librsvg2-bin).

32 px and up share one drawing. 16, 22 and 24 px each get their own: bigger
symbol, no shadows, a thin dark edge, and lines placed on whole pixels.
"""
import math
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
THEME = HERE.parent / "icons" / "Ember-Icons"
LARGE = (32, 48, 64, 128, 256)
SMALL = (16, 22, 24)
CURRENT = ""   # the icon being drawn
DARK = False   # build_dark.py turns this on

# Tiles for dark mode. Icons that are not listed look the same in both.
DARK_TILES = {"google-chrome": ("#3f434c", "#1f2127"), "chromium": ("#3a4352", "#1b2029"), "vlc": ("#4a3a2c", "#241a12"),
              "spotify": ("#1f4a31", "#0d2316"), "steam": ("#24405f", "#0a1424"), "telegram": ("#1f4a66", "#0e2232"),
              "discord": ("#33386e", "#171a38")}

# Outlines from Simple Icons (CC0), 24 x 24 grid.
FOX = "M22.778 8.048c-.505-1.215-1.53-2.528-2.333-2.943.654 1.283 1.033 2.57 1.177 3.53l.002.02c-1.314-3.278-3.544-4.6-5.366-7.477-.091-.147-.184-.292-.273-.446a3.545 3.545 0 01-.13-.24 2.118 2.118 0 01-.172-.46.03.03 0 00-.027-.03.038.038 0 00-.021 0l-.006.001a.037.037 0 00-.01.005L15.624 0c-2.585 1.515-3.657 4.168-3.932 5.856a6.197 6.197 0 00-2.305.587.297.297 0 00-.147.37c.057.162.24.24.396.17a5.622 5.622 0 012.008-.523l.067-.005a5.847 5.847 0 011.957.222l.095.03a5.816 5.816 0 01.616.228c.08.036.16.073.238.112l.107.055a5.835 5.835 0 01.368.211 5.953 5.953 0 012.034 2.104c-.62-.437-1.733-.868-2.803-.681 4.183 2.09 3.06 9.292-2.737 9.02a5.164 5.164 0 01-1.513-.292 4.42 4.42 0 01-.538-.232c-1.42-.735-2.593-2.121-2.74-3.806 0 0 .537-2 3.845-2 .357 0 1.38-.998 1.398-1.287-.005-.095-2.029-.9-2.817-1.677-.422-.416-.622-.616-.8-.767a3.47 3.47 0 00-.301-.227 5.388 5.388 0 01-.032-2.842c-1.195.544-2.124 1.403-2.8 2.163h-.006c-.46-.584-.428-2.51-.402-2.913-.006-.025-.343.176-.389.206-.406.29-.787.616-1.136.974-.397.403-.76.839-1.085 1.303a9.816 9.816 0 00-1.562 3.52c-.003.013-.11.487-.19 1.073-.013.09-.026.181-.037.272a7.8 7.8 0 00-.069.667l-.002.034-.023.387-.001.06C.386 18.795 5.593 24 12.016 24c5.752 0 10.527-4.176 11.463-9.661.02-.149.035-.298.052-.448.232-1.994-.025-4.09-.753-5.844z"
BLENDER = "M12.51 13.214c.046-.8.438-1.506 1.03-2.006a3.424 3.424 0 0 1 2.212-.79c.85 0 1.631.3 2.211.79.592.5.983 1.206 1.028 2.005.045.823-.285 1.586-.865 2.153a3.389 3.389 0 0 1-2.374.938 3.393 3.393 0 0 1-2.376-.938c-.58-.567-.91-1.33-.865-2.152"
BLENDER_BODY = "M7.35 14.831c.006.314.106.922.256 1.398a7.372 7.372 0 0 0 1.593 2.757 8.227 8.227 0 0 0 2.787 2.001 8.947 8.947 0 0 0 3.66.76 8.964 8.964 0 0 0 3.657-.772 8.285 8.285 0 0 0 2.785-2.01 7.428 7.428 0 0 0 1.592-2.762 6.964 6.964 0 0 0 .25-3.074 7.123 7.123 0 0 0-1.016-2.779 7.764 7.764 0 0 0-1.852-2.043h.002L13.566 2.55l-.02-.015c-.492-.378-1.319-.376-1.86.002-.547.382-.609 1.015-.123 1.415l-.001.001 3.126 2.543-9.53.01h-.013c-.788.001-1.545.518-1.695 1.172-.154.665.38 1.217 1.2 1.22V8.9l4.83-.01-8.62 6.617-.034.025c-.813.622-1.075 1.658-.563 2.313.52.667 1.625.668 2.447.004L7.414 14s-.069.52-.063.831z"
PLANE = "M16.906 7.224c.1-.002.321.023.465.14a.506.506 0 0 1 .171.325c.016.093.036.306.02.472-.18 1.898-.962 6.502-1.36 8.627-.168.9-.499 1.201-.82 1.23-.696.065-1.225-.46-1.9-.902-1.056-.693-1.653-1.124-2.678-1.8-1.185-.78-.417-1.21.258-1.91.177-.184 3.247-2.977 3.307-3.23.007-.032.014-.15-.056-.212s-.174-.041-.249-.024c-.106.024-1.793 1.14-5.061 3.345-.48.33-.913.49-1.302.48-.428-.008-1.252-.241-1.865-.44-.752-.245-1.349-.374-1.297-.789.027-.216.325-.437.893-.663 3.498-1.524 5.83-2.529 6.998-3.014 3.332-1.386 4.025-1.627 4.476-1.635z"
DISCORD = "M20.317 4.3698a19.7913 19.7913 0 00-4.8851-1.5152.0741.0741 0 00-.0785.0371c-.211.3753-.4447.8648-.6083 1.2495-1.8447-.2762-3.68-.2762-5.4868 0-.1636-.3933-.4058-.8742-.6177-1.2495a.077.077 0 00-.0785-.037 19.7363 19.7363 0 00-4.8852 1.515.0699.0699 0 00-.0321.0277C.5334 9.0458-.319 13.5799.0992 18.0578a.0824.0824 0 00.0312.0561c2.0528 1.5076 4.0413 2.4228 5.9929 3.0294a.0777.0777 0 00.0842-.0276c.4616-.6304.8731-1.2952 1.226-1.9942a.076.076 0 00-.0416-.1057c-.6528-.2476-1.2743-.5495-1.8722-.8923a.077.077 0 01-.0076-.1277c.1258-.0943.2517-.1923.3718-.2914a.0743.0743 0 01.0776-.0105c3.9278 1.7933 8.18 1.7933 12.0614 0a.0739.0739 0 01.0785.0095c.1202.099.246.1981.3728.2924a.077.077 0 01-.0066.1276 12.2986 12.2986 0 01-1.873.8914.0766.0766 0 00-.0407.1067c.3604.698.7719 1.3628 1.225 1.9932a.076.076 0 00.0842.0286c1.961-.6067 3.9495-1.5219 6.0023-3.0294a.077.077 0 00.0313-.0552c.5004-5.177-.8382-9.6739-3.5485-13.6604a.061.061 0 00-.0312-.0286z"


# ---------------------------------------------------------------- helpers
def squircle(cx, cy, r, n=4.85, steps=160):
    """The Ember tile outline (measured from the existing icons)."""
    pts = []
    for i in range(steps):
        t = 2 * math.pi * i / steps
        c, s = math.cos(t), math.sin(t)
        pts.append("%.3f %.3f" % (cx + r * math.copysign(abs(c) ** (2 / n), c),
                                  cy + r * math.copysign(abs(s) ** (2 / n), s)))
    return "M" + "L".join(pts) + "Z"


def grad(id, *stops, x2=0, y2=1):
    s = "".join(f'<stop offset="{i / (len(stops) - 1):.3f}" stop-color="{c}"/>' for i, c in enumerate(stops))
    return f'<linearGradient id="{id}" x1="0" y1="0" x2="{x2}" y2="{y2}">{s}</linearGradient>'


def place(body, cx, cy, scale, ox=12, oy=12):
    """Scale a drawing and put its point (ox, oy) at (cx, cy)."""
    return f'<g transform="translate({cx} {cy}) scale({scale}) translate({-ox} {-oy})">{body}</g>'


def large(tile, art, defs=""):
    tile = DARK and DARK_TILES.get(CURRENT) or tile
    sq = squircle(128, 125.5, 119)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256">
<defs>{grad("tile", *tile)}{grad("rim", "#fff", "#fff", "#000", "#000")}
<clipPath id="clip"><path d="{sq}"/></clipPath>
<filter id="drop" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="5"/></filter>
<filter id="lift" x="-30%" y="-30%" width="160%" height="160%"><feDropShadow dx="0" dy="5" stdDeviation="4.5" flood-color="#000" flood-opacity=".3"/></filter>
{defs}</defs>
<path d="{sq}" transform="translate(0 4)" opacity=".36" filter="url(#drop)"/>
<path d="{sq}" fill="url(#tile)"/>
<g clip-path="url(#clip)"><path d="{sq}" fill="none" stroke="url(#rim)" stroke-opacity=".42" stroke-width="7"/>{art}</g>
</svg>
'''


def small(size, tile, art, defs=""):
    tile = DARK and DARK_TILES.get(CURRENT) or tile
    # 16 uses every pixel; 22 and 24 keep the usual 1 px margin.
    r = size / 2 - (0 if size == 16 else 1)
    sq = squircle(size / 2, size / 2, r)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {size} {size}">
<defs>{grad("tile", *tile)}<clipPath id="clip"><path d="{sq}"/></clipPath>{defs}</defs>
<path d="{sq}" fill="url(#tile)"/>
<g clip-path="url(#clip)"><path d="{sq}" fill="none" stroke="#000" stroke-opacity=".2" stroke-width="2"/>{art}</g>
</svg>
'''


# ---------------------------------------------------------------- icons
# Each returns an SVG for one pixel size. size >= 32 means the full drawing.
def firefox(size):
    tile = ("#5b3fc4", "#21124f")
    fox = grad("fox", "#ffe14d", "#ff9a1f", "#ff4b3a", "#e3206e", x2=-.25) + grad("globe", "#a77bff", "#4b2fd0")
    art = f'<circle cx="11.9" cy="12.6" r="6.4" fill="url(#globe)"/><path d="{FOX}" fill="url(#fox)"/>'
    if size >= 32:
        return large(tile, f'<g filter="url(#lift)">{place(art, 128, 124, 7.3)}</g>', fox)
    return small(size, tile, place(art, size / 2, size / 2, {16: .56, 22: .7, 24: .77}[size]), fox)


def rings(cx, cy, r, colors, hub, gap="#fff"):
    """Chrome's wheel: three swirled segments around a hub."""
    inner = r * .5
    out = ""
    for i, color in enumerate(colors):
        a = math.radians(-150 + 120 * i)
        b = a + math.radians(120)
        # Each seam runs along a tangent of the inner circle.
        t = math.acos(inner / r)
        p = lambda ang, rad: "%.3f %.3f" % (cx + rad * math.cos(ang), cy + rad * math.sin(ang))
        out += (f'<path fill="{color}" d="M{p(a, r)}A{r} {r} 0 0 1 {p(b, r)}'
                f'L{p(b - t, inner)}A{inner} {inner} 0 0 0 {p(a - t, inner)}Z"/>')
    return out + f'<circle cx="{cx}" cy="{cy}" r="{r * .5}" fill="{gap}"/><circle cx="{cx}" cy="{cy}" r="{r * .385}" fill="{hub}"/>'


def wheel(size, tile, top, right, left, hub, defs):
    if size >= 32:
        return large(tile, f'<g filter="url(#lift)">{rings(128, 124, 82, (top, right, left), hub)}</g>', defs)
    return small(size, tile, rings(size / 2, size / 2, {16: 6, 22: 8, 24: 9}[size], (top, right, left), hub), defs)


def chrome(size):
    return wheel(size, ("#ffffff", "#dfe4ec"), "url(#r)", "url(#y)", "url(#g)", "url(#b)",
                 grad("r", "#f4584a", "#dc3527") + grad("y", "#ffd54a", "#f7b500") +
                 grad("g", "#3fbf63", "#1b8f40") + grad("b", "#5aa2ff", "#1c66dc"))


def chromium(size):
    return wheel(size, ("#ffffff", "#dbe6f6"), "url(#r)", "url(#y)", "url(#g)", "url(#b)",
                 grad("r", "#2f6bd0", "#2355b0") + grad("y", "#8cc0ff", "#62a2f2") +
                 grad("g", "#4f90ec", "#3474d6") + grad("b", "#2f6fdc", "#194aa6"))


def vlc(size):
    tile = ("#fff4e6", "#f6cfa2")
    defs = grad("o", "#ffa62b", "#f26a00", x2=.6) + grad("w", "#ffffff", "#dfe3ea", x2=.6)
    if size >= 32:
        # Cone edges: x = 128 -/+ (11 + .3143 * (y - 38))
        half = lambda y: 11 + (y - 38) * .3143

        def band(y0, y1, fill):
            d0, d1 = half(y0), half(y1)
            return (f'<path fill="{fill}" d="M{128 - d0} {y0}Q128 {y0 + d0 * .36} {128 + d0} {y0}'
                    f'L{128 + d1} {y1}Q128 {y1 + d1 * .36} {128 - d1} {y1}Z"/>')
        art = ('<path fill="url(#o)" d="M62 156H194Q201 156 203 163L216 199Q219 210 208 210H48Q37 210 40 199L53 163Q55 156 62 156Z"/>'
               '<ellipse cx="128" cy="178" rx="62" ry="15" fill="#a84300" opacity=".35"/>')
        cone = (f'<ellipse cx="128" cy="38.5" rx="11" ry="4" fill="#ffc266"/>' + band(38, 72, "url(#o)") +
                band(72, 103, "url(#w)") + band(103, 137, "url(#o)") + band(137, 158, "url(#w)") + band(158, 174, "url(#o)"))
        return large(tile, f'<g filter="url(#lift)">{art}</g><g filter="url(#lift)">{cone}</g>', defs)
    # Whole-pixel rows: (y, height, half width at top, half width at bottom, color)
    o, w = "#f57c00", "#ffffff"
    rows = {16: [(2, 3, 1, 1.75, o), (5, 2, 1.75, 2.25, w), (7, 2, 2.25, 2.75, o), (9, 2, 2.75, 3.25, w)],
            22: [(3, 4, 1, 2, o), (7, 3, 2, 2.75, w), (10, 3, 2.75, 3.5, o), (13, 2, 3.5, 4, w)],
            24: [(3, 4, 1, 2, o), (7, 3, 2, 2.75, w), (10, 4, 2.75, 3.75, o), (14, 3, 3.75, 4.5, w)]}[size]
    base = {16: (2, 11, 12, 3), 22: (3, 15, 16, 4), 24: (3, 17, 18, 4)}[size]
    m = size / 2
    art = '<rect x="%s" y="%s" width="%s" height="%s" rx="1" fill="#e86a00"/>' % base
    for y, h, a, b, c in rows:
        art += f'<path fill="{c}" d="M{m - a} {y}H{m + a}L{m + b} {y + h}H{m - b}Z"/>'
    return small(size, ("#ffe9cf", "#efbd86"), art)


def blender(size):
    tile = ("#3d4a5e", "#161c27")
    defs = grad("o", "#ffb340", "#f26a00") + grad("e", "#62b0ff", "#1b62c9")
    art = (f'<path d="{BLENDER_BODY}" fill="url(#o)"/><ellipse cx="15.7" cy="13.2" rx="5.5" ry="5" fill="#fff"/>'
           f'<path d="{BLENDER}" fill="url(#e)"/>')
    if size >= 32:
        return large(tile, f'<g filter="url(#lift)">{place(art, 126, 124, 7.6)}</g>', defs)
    return small(size, tile, place(art, size / 2, size / 2, {16: .6, 22: .76, 24: .83}[size]), defs)


def spotify(size):
    tile = ("#4fe082", "#138a42")
    if size >= 32:
        art = ('<g fill="none" stroke="url(#w)" stroke-linecap="round" filter="url(#lift)">'
               '<path stroke-width="23" d="M53 92Q134 66 205 105"/><path stroke-width="19" d="M62 133Q132 112 192 145"/>'
               '<path stroke-width="15.5" d="M70 171Q130 154 180 181"/></g>')
        # userSpaceOnUse, or each wave would be shaded on its own
        return large(tile, art, '<linearGradient id="w" gradientUnits="userSpaceOnUse" x1="0" y1="70" x2="0" y2="190">'
                                '<stop offset="0" stop-color="#fff"/><stop offset="1" stop-color="#dff5e7"/></linearGradient>')
    p = {16: ((2, "M3 5.500Q8.500 3.500 13 6"), (1.7, "M3.500 9Q8.500 7.300 12.300 9.500"), (1.4, "M4 12Q8.300 10.800 11.500 12.600")),
         22: ((2.4, "M4.700 7.700Q11.800 5.200 17.700 8.500"), (2, "M5.300 11.700Q11.500 9.800 16.500 12.500"), (1.7, "M6 15.300Q11.300 13.800 15.400 16")),
         24: ((2.6, "M5 8.400Q12.800 5.700 19.300 9.300"), (2.2, "M5.700 12.800Q12.500 10.700 18 13.700"), (1.8, "M6.500 16.700Q12.300 15.200 16.800 17.500"))}[size]
    return small(size, ("#35cf6c", "#0f7d3a"), '<g fill="none" stroke="#fff" stroke-linecap="round">' +
                 "".join(f'<path stroke-width="{w}" d="{d}"/>' for w, d in p) + "</g>")


def steam(size):
    tile = ("#3f78b5", "#0d1a33")
    if size >= 32:
        art = ('<g filter="url(#lift)"><g fill="url(#w)"><path d="M-6 118L92 158L78 192L-6 158Z"/>'
               '<path d="M118 91L70 156L106 184L178 133Z"/><circle cx="162" cy="96" r="46"/><circle cx="88" cy="172" r="34"/></g></g>'
               '<circle cx="162" cy="96" r="30" fill="#16294a"/><circle cx="162" cy="96" r="22" fill="url(#w)"/>'
               '<path d="M72 153A25 25 0 1 1 66 184" fill="none" stroke="#16294a" stroke-width="7" stroke-linecap="round"/>')
        return large(tile, art, '<linearGradient id="w" gradientUnits="userSpaceOnUse" x1="0" y1="50" x2="0" y2="206">'
                                '<stop offset="0" stop-color="#fff"/><stop offset="1" stop-color="#d5dde8"/></linearGradient>')
    # big wheel (x, y, r, hole), small wheel (x, y, r), rod width
    bx, by, br, hole, sx, sy, sr, w = {16: (10.5, 5.5, 3.5, 1.5, 5, 11, 2.5, 2.4), 22: (14, 8, 5, 2.4, 7, 15, 3.5, 3),
                                       24: (15, 9, 5, 2.4, 8, 16, 4, 3.4)}[size]
    dot = "" if size == 16 else f'<circle cx="{sx}" cy="{sy}" r="1.3" fill="#16294a"/>'
    return small(size, ("#336aa6", "#0d1a33"),
                 f'<g stroke="#fff" stroke-width="{w}"><path d="M-1 {sy - sr * 1.25}L{sx} {sy}L{bx} {by}" fill="none"/></g>'
                 f'<circle cx="{bx}" cy="{by}" r="{br}" fill="#fff"/><circle cx="{sx}" cy="{sy}" r="{sr}" fill="#fff"/>'
                 f'<circle cx="{bx}" cy="{by}" r="{hole}" fill="#1f4271"/>{dot}')


def telegram(size):
    tile = ("#62ccff", "#1a80d4")
    if size >= 32:
        art = f'<path d="{PLANE}" fill="url(#w)"/><path d="M9.700 14.300L10.100 17.900L11.900 15.900Z" fill="#a9c9e2"/>'
        return large(tile, f'<g filter="url(#lift)">{place(art, 122, 124, 13.2, 11.5, 12.6)}</g>', grad("w", "#ffffff", "#e1e9f2"))
    return small(size, ("#3db4f2", "#1670c4"),
                 place(f'<path d="{PLANE}" fill="#fff"/>', size / 2 - .4, size / 2, {16: 1.0, 22: 1.25, 24: 1.4}[size], 11.5, 12.6))


def discord(size):
    tile = ("#8791ff", "#3f47d6")
    eyes = lambda rx, ry: f'<g fill="#4a52de"><ellipse cx="8.020" cy="12.900" rx="{rx}" ry="{ry}"/><ellipse cx="15.995" cy="12.900" rx="{rx}" ry="{ry}"/></g>'
    face = f'<path d="{DISCORD}" fill="url(#w)"/>'
    if size >= 32:
        return large(tile, f'<g filter="url(#lift)">{place(face, 128, 124, 7)}</g>' + place(eyes(2.157, 2.419), 128, 124, 7), grad("w", "#ffffff", "#dfe3f0"))
    return small(size, ("#6b76f7", "#3f47d6"),
                 place(face + eyes(2.2, 2.5), size / 2, size / 2, {16: .54, 22: .7, 24: .76}[size]), grad("w", "#fff", "#fff"))


ICONS = {"firefox": firefox, "google-chrome": chrome, "chromium": chromium, "vlc": vlc, "blender": blender,
         "spotify": spotify, "steam": steam, "telegram": telegram, "discord": discord}


def start(size):
    """The start button: three panels."""
    def panel(x, y, w, h, r):
        return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="url(#p)"/>'
    box, parts = {16: (16, ((1, 1, 6, 14, 1.8), (9, 1, 6, 5, 1.6), (9, 8, 6, 7, 1.8))),
                  22: (22, ((2, 2, 8, 18, 2.2), (12, 2, 8, 7, 2), (12, 11, 8, 9, 2.2))),
                  24: (24, ((2, 2, 9, 20, 2.4), (13, 2, 9, 8, 2.2), (13, 12, 9, 10, 2.4)))}.get(
        size, (256, ((26, 26, 92, 204, 24), (134, 26, 96, 84, 24), (134, 126, 96, 104, 24))))
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {box} {box}"><defs><linearGradient id="p" gradientUnits="userSpaceOnUse" '
            f'x1="{box * .15}" y1="{box * .1}" x2="{box * .85}" y2="{box * .9}"><stop offset="0" stop-color="#ffd27a"/>'
            f'<stop offset=".5" stop-color="#f5982c"/><stop offset="1" stop-color="#e2562f"/></linearGradient></defs>'
            + "".join(panel(*q) for q in parts) + "</svg>")


PLACES = {"start-here-kde": start}


def write(theme, names):
    global CURRENT
    for name in names:
        CURRENT = name
        for size in LARGE + SMALL:
            out = theme / f"{size}x{size}" / ("places" if name in PLACES else "apps") / f"{name}.png"
            subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), "-o", str(out)],
                           input=(PLACES | ICONS)[name](size).encode(), check=True)
        print("drew", name)


def main():
    names = sys.argv[1:] or list(PLACES | ICONS)
    unknown = [n for n in names if n not in PLACES | ICONS]
    if unknown:
        sys.exit(f"Unknown icon: {', '.join(unknown)}. Pick from: {', '.join(PLACES | ICONS)}")
    write(THEME, names)


if __name__ == "__main__":
    main()
