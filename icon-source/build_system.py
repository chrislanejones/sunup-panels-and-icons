#!/usr/bin/env python3
"""Draws the Ember system icons: Wi-Fi, sound, battery, power, windows, arrows.

    python3 icon-source/build_system.py

Needs the Python package shapely.

Everything is drawn on a 22 x 22 grid with 2 px rounded lines. Lines are turned
into solid shapes, because GTK apps can only recolor solid shapes. The colors
come from the color scheme, so the icons follow light and dark mode.
"""
import math
import shutil
from pathlib import Path

from shapely import affinity
from shapely.geometry import LineString, MultiPolygon, Point, Polygon
from shapely.ops import unary_union

THEME = Path(__file__).resolve().parent.parent / "icons" / "Ember-Icons"
W = 2          # line width
GAP = 1.3      # space around badges and slashes
DIM = .32      # the unlit part of a level
Q = 16


# ------------------------------------------------------------ drawing kit
def line(*pts, w=W):
    return LineString(pts).buffer(w / 2, quad_segs=Q)


def disc(x, y, r):
    return Point(x, y).buffer(r, quad_segs=32)


def arc(x, y, r, a0, a1, w=W):
    """Angles in degrees: 0 is right, 90 is down."""
    n = max(8, int(abs(a1 - a0) / 3))
    return line(*[(x + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)),
                   y + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)], w=w)


def ring(x, y, r, w=W):
    return disc(x, y, r + w / 2) - disc(x, y, r - w / 2)


def box(x0, y0, x1, y1, r=0):
    p = Polygon([(x0 + r, y0 + r), (x1 - r, y0 + r), (x1 - r, y1 - r), (x0 + r, y1 - r)])
    return p.buffer(r, quad_segs=Q) if r else p


def frame(x0, y0, x1, y1, r, w=W):
    """Outlined box. The numbers are its outer edge."""
    return box(x0, y0, x1, y1, r) - box(x0 + w, y0 + w, x1 - w, y1 - w, max(.3, r - w))


def poly(*pts, r=0):
    """Filled shape with rounded corners. The points are its outer edge."""
    p = Polygon(pts)
    return p.buffer(-r).buffer(r, quad_segs=Q) if r else p


def u(*s):
    return unary_union(s)


def mirror(s):
    return affinity.scale(s, -1, 1, origin=(11, 11))


def turn(s, deg):
    return affinity.rotate(s, deg, origin=(11, 11))


def slashed(s):
    bar = line((4, 4), (18, 18))
    return u(s - line((4, 4), (18, 18), w=W + 2 * GAP), bar)


class Icon:
    """Layers of (shape, opacity, color class)."""
    def __init__(self, *layers):
        self.layers = [(l if isinstance(l, tuple) else (l, 1, "Text")) for l in layers]

    def map(self, f):
        return Icon(*[(f(s), o, c) for s, o, c in self.layers])

    def badge(self, shape, color="Text"):
        out = self.map(lambda s: s - shape.buffer(GAP, quad_segs=Q))
        out.layers.append((shape, 1, color))
        return out

    def dim(self):
        return Icon(*[(s, DIM, c) for s, o, c in self.layers])

    def plain(self):
        return Icon(*[(s, o, "Text") for s, o, c in self.layers])


def levels(parts, lit):
    on, off = parts[:lit], parts[lit:]
    return Icon(*([(u(*off), DIM, "Text")] if off else []), *([u(*on)] if on else []))


# badges, bottom right corner
LOCK = u(box(13, 15.5, 20.5, 20.5, 1.2), arc(16.75, 14.6, 2, 180, 360, 1.5), line((14.75, 14.6), (14.75, 16), w=1.5), line((18.75, 14.6), (18.75, 16), w=1.5))
ALERT = u(line((18, 11.5), (18, 16), w=2.2), disc(18, 19.3, 1.3))
CROSS = u(line((14.5, 14.5), (19.5, 19.5)), line((19.5, 14.5), (14.5, 19.5)))
UPDATE = u(line((17, 14), (17, 20), w=1.8), line((14.3, 17.3), (17, 20), (19.7, 17.3), w=1.8))
LEAF_BADGE = poly((13, 21), (13, 16.5), (15.5, 14), (21, 13.5), (20.5, 18.5), (18, 21), r=1)
BOLT_BADGE = poly((18, 9.5), (12.6, 16.3), (16, 16.3), (14.8, 21.5), (20.4, 14.4), (17, 14.4), r=.25)
FAST_BADGE = u(line((14.3, 17), (17, 14.3), (19.7, 17), w=1.8), line((14.3, 20.5), (17, 17.8), (19.7, 20.5), w=1.8))

# ------------------------------------------------------------ glyphs
# network
WIFI = [disc(11, 17, 1.7)] + [arc(11, 17, r, -134, -46) for r in (5, 8.7, 12.4)]
GLOBE = u(ring(11, 11, 7), line((4, 11), (18, 11), w=1.6),
          affinity.scale(disc(11, 11, 8), .5, 1) - affinity.scale(disc(11, 11, 8), .3, 1))
SHIELD_OUT = Polygon([(11, 2)] + [(18.5, 5), (18.5, 11), (17.2, 14.8), (14.6, 17.8), (11, 20), (7.4, 17.8), (4.8, 14.8), (3.5, 11), (3.5, 5)]).buffer(-.9).buffer(.9, quad_segs=Q)
SHIELD = u(SHIELD_OUT - SHIELD_OUT.buffer(-W), disc(11, 9.5, 2), line((11, 10), (11, 13.5), w=1.8))
PLANE = u(line((11, 3.3), (11, 18), w=2.8), poly((11, 7), (20, 13), (20, 15.5), (11, 13), (2, 15.5), (2, 13), r=.7),
          poly((11, 15.5), (15, 18.5), (15, 20.3), (11, 19.2), (7, 20.3), (7, 18.5), r=.6))
_link = frame(1.7, 7.3, 11.6, 14.7, 3.7) - box(8.7, 8, 12, 14)
LINK = turn(u(_link, mirror(_link), line((8, 11), (14, 11))), -45)
TREE = u(box(8, 3, 14, 8, 1.2), box(2.5, 14, 8.5, 19, 1.2), box(13.5, 14, 19.5, 19, 1.2), line((11, 8), (11, 11)),
         line((5.5, 14), (5.5, 11), (16.5, 11), (16.5, 14), w=1.8))
HOTSPOT = u(disc(11, 11, 2), *[arc(11, 11, r, a - 48, a + 48) for r in (5, 8.5) for a in (0, 180)])
BARS = [box(x, t, x + 3, 18, 1) for x, t in ((3, 14), (7.33, 11), (11.66, 7.5), (16, 4))]
RUNE = line((6, 6.5), (15.5, 14.8), (11, 19), (11, 3), (15.5, 7.2), (6, 15.5), w=1.9)
RUNE_ON = u(RUNE, disc(3.7, 11, 1.3), disc(18.3, 11, 1.3))
# sound
SPEAKER = poly((2, 7.5), (5.5, 7.5), (10.5, 3), (10.5, 19), (5.5, 14.5), (2, 14.5), r=.9)
WAVES = [arc(8.5, 11, r, -42, 42, 1.8) for r in (4.5, 7.7, 10.9)]
MUTE = u(line((13.7, 8.3), (19, 13.7)), line((19, 8.3), (13.7, 13.7)))
MIC_BODY = box(8, 2, 14, 13, 3)
MIC_STAND = u(arc(11, 10, 6, 0, 180), line((11, 16), (11, 19)), line((8, 19), (14, 19)))
PHONES = u(arc(11, 11.5, 7.2, 180, 360), box(2.5, 11, 7, 18.5, 1.6), box(15, 11, 19.5, 18.5, 1.6))
HEADSET = u(arc(11, 10, 7.2, 180, 360), box(2.5, 9.5, 7, 16, 1.6), box(15, 9.5, 19.5, 16, 1.6), line((18.2, 15), (17.2, 18), (13, 19), w=1.7))
SPEAKER_BOX = u(frame(4, 2, 18, 20, 3), ring(11, 13, 2.6), disc(11, 6.7, 1.3))
# brightness, notifications, night light
RAYS = lambda r0, r1, w: u(*[line((11 + r0 * math.cos(a), 11 + r0 * math.sin(a)), (11 + r1 * math.cos(a), 11 + r1 * math.sin(a)), w=w)
                            for a in [math.pi / 4 * i for i in range(8)]])
SUN = u(disc(11, 11, 4), RAYS(7, 8.2, 1.8))
SUN_LOW = u(ring(11, 11, 3.1, 1.8), RAYS(7, 7.05, 2))
_bell = u(disc(11, 9, 6), poly((5, 9), (17, 9), (17, 12.5), (19.3, 16.5), (2.7, 16.5), (5, 12.5))).buffer(-.7).buffer(.7, quad_segs=Q)
_clap = u(line((9.3, 19.2), (12.7, 19.2), w=1.9), line((11, 2.6), (11, 4), w=1.9))
BELL = u(_bell - _bell.buffer(-1.9, quad_segs=Q), _clap)
BELL_FULL = u(_bell, _clap)
MOON = (disc(10.5, 11.5, 8) - disc(14.6, 7.8, 6.9)).buffer(-.6).buffer(.6, quad_segs=Q)
STAR = poly((15.2, 4), (16.1, 6.6), (18.7, 7.5), (16.1, 8.4), (15.2, 11), (14.3, 8.4), (11.7, 7.5), (14.3, 6.6), r=.15)
# power
POWER = u(arc(11, 12, 7, -52, 232), line((11, 3), (11, 10.5)))
REBOOT = u(arc(11, 11.5, 7, -20, 290), poly((11.6, 1.2), (17.6, 5), (11.6, 9), r=.7))
SLEEP = u(affinity.scale(MOON, .86, .86, origin=(3, 19)), line((13.5, 3.5), (18.5, 3.5), (13.5, 9), (18.5, 9), w=1.8))
_arm = u(line((11, 11), (11, 3)), line((8.5, 4), (11, 6.5), (13.5, 4), w=1.7))
SNOW = u(*[turn(_arm, 60 * i) for i in range(6)])
PADLOCK = u(box(4, 9.5, 18, 20, 2.6) - u(disc(11, 13.7, 1.6), line((11, 14), (11, 16.3), w=1.5)),
            arc(11, 7, 4, 180, 360), line((7, 7), (7, 10)), line((15, 7), (15, 10)))
LOGOUT = u(frame(3, 3, 17, 19, 3) - box(9.5, 0, 22, 22), line((9, 4), (10, 4)), line((9, 18), (10, 18)), line((9, 11), (18, 11)), line((14.3, 7.3), (18, 11), (14.3, 14.7)))
PERSON = lambda x, y, k: u(disc(x, y, 3.3 * k), (disc(x, y + 11 * k, 6.5 * k) & box(x - 9, y, x + 9, y + 10.2 * k)).buffer(-.5).buffer(.5, quad_segs=Q))
SWITCH = u(PERSON(8, 6.3, 1), line((14, 7), (20, 7), w=1.7), line((17.8, 4.8), (20, 7), (17.8, 9.2), w=1.7),
           line((20, 13.5), (15.3, 13.5), w=1.7), line((17.3, 11.3), (15.1, 13.5), (17.3, 15.7), w=1.7))
_front = PERSON(8, 6.8, 1)
USERS = u(_front, PERSON(15, 7.5, .85) - _front.buffer(GAP))
SAVE = u(line((11, 3), (11, 13)), line((7, 9.2), (11, 13.2), (15, 9.2)), line((4, 14), (4, 18), (18, 18), (18, 14)))
CUP = u(frame(3, 9, 15, 19, 3), arc(15, 13.2, 3, -90, 90, 1.8))
STEAM = u(line((7, 3.5), (7, 6.3), w=1.8), line((11, 3.5), (11, 6.3), w=1.8))
LEAF = poly((4.5, 17.5), (3.6, 11), (7, 6), (12, 4), (19, 3.3), (18.5, 10), (16.3, 14.8), (11.5, 18.3), r=2) - line((3, 19), (13.5, 8.5), w=1.5)
LEAF = u(LEAF, line((3.2, 18.8), (5, 17), w=1.8) - box(5.2, 0, 22, 22))
GAUGE = lambda a: u(arc(11, 12.5, 7.5, 150, 390), line((11, 12.5), (11 + 4.6 * math.cos(math.radians(a)), 12.5 + 4.6 * math.sin(math.radians(a)))), disc(11, 12.5, 1.7))
# settings, camera, windows
_tooth = poly((9.3, 1.6), (12.7, 1.6), (13.6, 6), (8.4, 6), r=.5)
GEAR = u(disc(11, 11, 7), *[turn(_tooth, 45 * i) for i in range(8)]).buffer(-.35).buffer(.35, quad_segs=Q) - disc(11, 11, 3.1)
DISPLAY = u(frame(1.8, 3, 20.2, 15.6, 2.6), box(9.6, 15, 12.4, 18.6), box(6.4, 17.6, 15.6, 19.5, .9))
USB = u(box(5, 8.4, 17, 20.6, 2.8) - box(8.2, 12.4, 13.8, 14.2, .8), frame(6.9, 1.6, 15.1, 10, 1.3) - box(5, 8.4, 17, 11))
EYE = u(poly(*[(11 + 10 * math.cos(a) , 11 + 6.6 * math.sin(a) * abs(math.sin(a)) ** .25) for a in [i * math.pi / 30 for i in range(60)]], r=.4)) - (disc(11, 11, 4.4) - disc(11, 11, 2.2))
BUG = u(box(6.8, 7, 15.2, 19.4, 4.2) - line((11, 10), (11, 18), w=1.3), arc(11, 7.2, 2.9, 180, 360, w=2.4),
        *[line((a, b), (c, d), w=1.7) for a, b, c, d in ((6.6, 10, 2.8, 7.8), (6.4, 13.2, 2, 13.2), (6.8, 16.4, 3, 18.8), (15.4, 10, 19.2, 7.8), (15.6, 13.2, 20, 13.2), (15.2, 16.4, 19, 18.8))])
BOOK = u(frame(2, 3.6, 12, 18, 1.8, w=1.9), frame(10, 3.6, 20, 18, 1.8, w=1.9))
MARKER = u(poly((6.2, 11.4), (14.6, 2.6), (19.4, 7.2), (10.8, 15.8), r=.6), poly((4.9, 12.7), (9.5, 17.1), (7.6, 18.2), (3.6, 17.6), r=.3), line((11.6, 19.4), (19.2, 19.4), w=1.9))
SWITCHES = u(box(2, 3, 20, 10, 3.5) - disc(16.5, 6.5, 2.1), frame(2, 12, 20, 19, 3.5, 1.7), disc(5.6, 15.5, 1.7))
_cam = u(box(2, 5.5, 20, 19, 2.8), poly((6.3, 7), (8, 3), (14, 3), (15.7, 7), r=.8))
CAMERA = u(_cam - _cam.buffer(-1.9), ring(11, 12, 2.9, 1.9))
VIDEO = u(box(2, 5, 14, 17, 2.8), poly((15, 10), (20, 6), (20, 16), (15, 12), r=.8))
CLOSE = u(line((5.5, 5.5), (16.5, 16.5)), line((16.5, 5.5), (5.5, 16.5)))
MINIMIZE = line((5, 11), (17, 11))
MAXIMIZE = frame(4, 4, 18, 18, 3)
_fw = box(3, 7, 15, 19, 2.8)
RESTORE = u(frame(3, 7, 15, 19, 2.8), frame(7, 3, 19, 15, 2.8) - _fw.buffer(1))
CHEVRON = line((5, 14), (11, 8), (17, 14))
ABOVE = u(line((5, 4), (17, 4)), line((5.5, 14), (11, 8.5), (16.5, 14)), line((11, 9), (11, 18.5)))
SHADE = u(line((5, 4), (17, 4)), line((6, 15), (11, 10), (16, 15)))
PIN = turn(u(poly((7, 2), (15, 2), (15, 4), (14, 5), (14.3, 9.5), (17, 12), (17, 14), (5, 14), (5, 12), (7.7, 9.5), (8, 5), (7, 4), r=.5), line((11, 14), (11, 19.3), w=1.8)), 40)
CORNERS = u(*[turn(line((4, 8), (4, 4), (8, 4)), 90 * i) for i in range(4)])
CORNERS_IN = u(*[turn(line((8, 4), (8, 8), (4, 8)), 90 * i) for i in range(4)])
DESKTOP = u(frame(2, 2, 20, 16, 2.8), line((8, 19), (14, 19)), (disc(11, 12.3, 3.9) & box(0, 0, 22, 12.3)).buffer(-.3).buffer(.3), line((11, 15), (11, 19)))
# clipboard, and app categories in the start menu
CLIPBOARD = u(frame(4, 4, 18, 19, 2.8) - box(6.6, 0, 15.4, 7.6), box(7.9, 2.8, 14.1, 6.5, 1.3), line((8, 11), (14, 11), w=1.8), line((8, 14.7), (12, 14.7), w=1.8))
CYCLE = u(*[turn(u(arc(11, 11, 6.8, 195, 322), poly((17.9, 2.6), (19.2, 9.6), (12.4, 8.3), r=.6)), a) for a in (0, 180)])
CODE = u(line((6.8, 6), (2.5, 11), (6.8, 16)), line((15.2, 6), (19.5, 11), (15.2, 16)), line((12.6, 4), (9.4, 18), w=1.8))
SCHOOL = u(poly((11, 3.5), (21, 8.3), (11, 13.1), (1, 8.3), r=.6), (poly((5, 11.5), (11, 14.5), (17, 11.5), (17, 16), (11, 19), (5, 16), r=.8)), line((19.3, 9), (19.3, 14.5), w=1.6))
_pad = u(box(2, 6, 20, 17, 5.2))
GAMEPAD = _pad - u(line((5, 11.5), (9, 11.5), w=1.7), line((7, 9.5), (7, 13.5), w=1.7), disc(13.4, 13, 1.2), disc(16.2, 10.2, 1.2))
PALETTE = (disc(11, 11, 8.6) - u(disc(16.5, 16.8, 3.6), box(16.5, 14.5, 22, 22))).buffer(-.6).buffer(.6, quad_segs=Q) - u(disc(6.6, 11.6, 1.5), disc(8.8, 7.2, 1.5), disc(13.5, 6.8, 1.5), disc(16.2, 10.6, 1.4))
FILM = u(frame(2, 4, 20, 18, 3), poly((9, 7.5), (14.7, 11), (9, 14.5), r=.5))
PAGE = u(frame(4, 2, 18, 20, 3), line((8, 7.5), (14, 7.5), w=1.8), line((8, 11), (14, 11), w=1.8), line((8, 14.5), (11.5, 14.5), w=1.8))
FLASK = u(line((8, 3), (14, 3)), line((9, 3), (9, 8.5), (3.8, 17.2), (5, 19), (17, 19), (18.2, 17.2), (13, 8.5), (13, 3)), poly((7, 13.3), (15, 13.3), (18, 18.5), (4, 18.5), r=.4))
CHIP = u(frame(5, 5, 17, 17, 2.4), box(9, 9, 13, 13, .8), *[turn(line((x, 2.4), (x, 5), w=1.7), 90 * i) for i in range(4) for x in (8.6, 13.4)])
WRENCH = turn(u((disc(11, 5.8, 4.8) - box(9.2, 0, 12.8, 6)), line((11, 9), (11, 18.3), w=3.4)), 45)
TILES = u(box(3, 3, 10, 10, 2), box(12, 3, 19, 10, 2), box(3, 12, 10, 19, 2), box(12, 12, 19, 19, 2))
HELP = u(ring(11, 11, 8), arc(11, 8.8, 2.5, 180, 400, 1.8), line((12.9, 10.4), (11, 12.3), w=1.8), disc(11, 15.2, 1.2))
# media
PLAY = poly((5.5, 2.5), (19, 11), (5.5, 19.5), r=1.3)
PAUSE = u(box(5, 4, 9.5, 18, 1.5), box(12.5, 4, 17, 18, 1.5))
STOP = box(4.5, 4.5, 17.5, 17.5, 2.5)
SKIP = u(poly((4, 3.5), (15.5, 11), (4, 18.5), r=1.1), line((17, 5), (17, 17)))
SEEK = u(poly((2.5, 4.5), (11.5, 11), (2.5, 17.5), r=.9), poly((11, 4.5), (20, 11), (11, 17.5), r=.9))


def battery(pct, charging=False, profile="", low=False):
    shell = u(frame(2, 6, 18, 16, 3, 1.7), box(18.9, 9, 20.5, 13, .7))
    width = 10.6 * pct / 100
    color = "NegativeText" if low else "Text"
    layers = [(shell, 1, color)]
    if pct:
        layers.append((box(4.7, 8.7, 4.7 + max(1.6, width), 13.3, .8), 1, color))
    icon = Icon(*layers)
    # One badge at most. Charging matters more than the power profile.
    if charging:
        return icon.badge(BOLT_BADGE)
    if profile == "powersave":
        return icon.badge(LEAF_BADGE)
    if profile == "performance":
        return icon.badge(FAST_BADGE)
    return icon


# ------------------------------------------------------------ names
ICONS = {}


def add(icon, *names, rtl=False):
    """Every name also gets a one-color -symbolic version."""
    icon = icon if isinstance(icon, Icon) else Icon(icon)
    for name in names:
        ICONS[name] = icon
        ICONS[name + "-symbolic"] = icon.plain()
        if rtl:
            flipped = icon.map(mirror)
            ICONS[name + "-rtl"] = flipped
            ICONS[name + "-symbolic-rtl"] = ICONS[name + "-rtl-symbolic"] = flipped.plain()


def names():
    # Wi-Fi
    for pct, lit in ((0, 0), (20, 1), (40, 2), (60, 3), (80, 4), (100, 4)):
        w = levels(WIFI, lit)
        add(w, f"network-wireless-{pct}", f"network-wireless-connected-{pct:02d}")
        add(w.badge(ALERT), f"network-wireless-{pct}-limited")
        add(w.badge(LOCK), f"network-wireless-{pct}-locked")
    for lit, n in enumerate(("none", "weak", "ok", "good", "excellent")):
        add(levels(WIFI, lit), f"network-wireless-signal-{n}")
    for pct, lit in ((25, 2), (50, 3), (75, 3)):
        add(levels(WIFI, lit), f"network-wireless-connected-{pct}")
    add(u(*WIFI), "network-wireless", "network-wireless-on")
    add(slashed(u(*WIFI)), "network-wireless-off")
    add(levels(WIFI, 0), "network-wireless-available")
    add(levels(WIFI, 2), "network-wireless-acquiring")
    add(levels(WIFI, 0).badge(CROSS), "network-wireless-disconnected")
    add(HOTSPOT, "network-wireless-hotspot")
    # cable, mobile, VPN, airplane mode
    add(TREE, "network-wired", "network-wired-activated", "network-workgroup")
    add(Icon(TREE).badge(ALERT), "network-wired-activated-limited")
    add(Icon(TREE).badge(LOCK), "network-wired-activated-locked")
    add(Icon(TREE).dim(), "network-wired-available")
    add(Icon(TREE).dim().badge(CROSS), "network-wired-disconnected", "network-wired-unavailable")
    for pct, lit in ((0, 0), (20, 1), (40, 2), (60, 3), (80, 4), (100, 4)):
        add(levels(BARS, lit), f"network-mobile-{pct}")
        add(levels(BARS, lit).badge(LOCK), f"network-mobile-{pct}-locked")
    add(u(*BARS), "network-mobile-on")
    add(slashed(u(*BARS)), "network-mobile-off")
    add(levels(BARS, 0), "network-mobile-available")
    add(SHIELD, "network-vpn")
    add(turn(PLANE, 45), "network-flightmode-on")
    add(slashed(turn(PLANE, -45)), "network-flightmode-off")
    add(Icon(GLOBE).badge(ALERT), "network-limited")
    add(Icon(GLOBE).dim().badge(CROSS), "network-offline", "network-unavailable")
    add(LINK, "network-connect")
    add(slashed(LINK), "network-disconnect")
    # Bluetooth
    add(RUNE, "network-bluetooth", "network-wireless-bluetooth")
    add(RUNE_ON, "network-bluetooth-activated")
    add(Icon(RUNE).badge(LOCK), "network-bluetooth-activated-locked")
    add(slashed(RUNE), "network-bluetooth-inactive")
    # plain preferences-system-bluetooth is the colored app icon
    ICONS["preferences-system-bluetooth-symbolic"] = Icon(RUNE)
    ICONS["preferences-system-bluetooth-activated-symbolic"] = Icon(RUNE_ON)
    ICONS["preferences-system-bluetooth-inactive-symbolic"] = Icon(slashed(RUNE))
    # sound
    vol = lambda n: levels([SPEAKER] + WAVES, n + 1)
    add(u(SPEAKER, MUTE), "audio-volume-muted", "audio-off", rtl=True)
    add(vol(0), "audio-ready", rtl=True)
    add(vol(1), "audio-volume-low", rtl=True)
    add(vol(2), "audio-volume-medium", rtl=True)
    loud = u(SPEAKER, *WAVES)
    add(loud, "audio-volume-high", "audio-on", rtl=True)
    add(Icon((loud, 1, "NeutralText")), "audio-volume-high-warning", rtl=True)
    add(Icon((loud, 1, "NegativeText")), "audio-volume-high-danger", rtl=True)
    mic = u(MIC_BODY, MIC_STAND)
    add(mic, "audio-input-microphone", "microphone")
    add(slashed(mic), "microphone-sensitivity-muted", rtl=True)
    for n, top in (("low", 9.5), ("medium", 6), ("high", 0)):
        cut = box(0, 0, 22, top)
        add(Icon((MIC_BODY & cut, DIM, "Text"), u(MIC_BODY - cut, MIC_STAND)) if top else mic, f"microphone-sensitivity-{n}", rtl=True)
    add(PHONES, "audio-headphones")
    add(HEADSET, "audio-headset")
    add(SPEAKER_BOX, "audio-speakers", "audio-card")
    add(CLIPBOARD, "klipper", "edit-paste")
    # app categories in the start menu. Own names, because applications-* are colored app icons
    for shape, *kinds in ((CODE, "development"), (SCHOOL, "education"), (GAMEPAD, "games"), (PALETTE, "graphics"), (GLOBE, "internet", "network"),
                          (FILM, "multimedia"), (PAGE, "office"), (FLASK, "science", "education-science", "engineering"), (CHIP, "system"),
                          (WRENCH, "utilities", "accessories"), (TILES, "other", "all"), (HELP, "help")):
        for kind in kinds:
            ICONS[f"ember-category-{kind}"] = Icon(shape)
    # CachyOS and Arch updater in the tray
    for app in ("cachy-update", "arch-update"):
        for style in ("blue", "light", "dark"):
            ICONS[f"{app}-{style}"] = Icon(CYCLE)
            for cb in ("", "-cb"):
                ICONS[f"{app}_updates-available-{style}{cb}"] = Icon(CYCLE).badge(disc(17, 17, 3.6), "NeutralText")
    # battery
    for pct in range(0, 101, 10):
        for ch in (False, True):
            base = f"battery-{pct:03d}" + ("-charging" if ch else "")
            low = pct <= 10 and not ch
            add(battery(pct, ch, low=low), base)
            for p in ("powersave", "balanced", "performance"):
                add(battery(pct, ch, p, low), f"{base}-profile-{p}")
    for n, pct in (("empty", 0), ("caution", 10), ("low", 20), ("good", 70), ("full", 100)):
        add(battery(pct, low=pct <= 10), f"battery-{n}")
        add(battery(pct, True), f"battery-{n}-charging")
    add(battery(100, True), "battery-full-charged", "battery-ups")
    add(battery(0).dim().badge(CROSS), "battery-missing")
    add(LEAF, "battery-profile-powersave")
    add(GAUGE(-90), "battery-profile-balanced")
    add(GAUGE(-35), "battery-profile-performance")
    # brightness, notifications, night light
    add(SUN, "brightness-high", "high-brightness", "video-display-brightness", "redshift-status-day")
    add(SUN_LOW, "brightness-low", "low-brightness")
    add(BELL, "notifications", "notification-inactive", "notification-empty", "notification-progress-inactive")
    add(BELL_FULL, "notification-active", "notification-progress-active")
    add(slashed(BELL), "notifications-disabled", "notification-disabled")
    add(u(MOON, STAR), "redshift-status-on")
    add(mirror(slashed(mirror(MOON))), "redshift-status-off")
    # power and session
    add(POWER, "system-shutdown")
    add(REBOOT, "system-reboot")
    add(Icon(POWER).badge(UPDATE), "system-shutdown-update")
    add(Icon(REBOOT).badge(UPDATE), "system-reboot-update")
    add(SLEEP, "system-suspend")
    add(SNOW, "system-hibernate", "system-suspend-hibernate")
    add(u(CUP, STEAM), "system-suspend-inhibited")
    add(CUP, "system-suspend-uninhibited")
    add(PADLOCK, "system-lock-screen")
    add(LOGOUT, "system-log-out", rtl=True)
    add(SWITCH, "system-switch-user")
    add(USERS, "system-users")
    add(SAVE, "system-save-session")
    # settings, camera, windows, desktop
    add(GEAR, "configure", "settings-configure")
    ICONS["preferences-system-time-symbolic"] = Icon(u(ring(11, 11, 8.2), line((11, 6.4), (11, 11), (14.2, 13))))
    add(MARKER, "draw-highlight")
    add(slashed(EYE), "view-hidden", "hint")
    add(EYE, "view-visible")
    add(BUG, "tools-report-bug")
    add(BOOK, "help-contents")
    add(HELP, "help-contextual", "help-hint")
    add(USB, "device-notifier")
    add(DISPLAY, "preferences-desktop-display-randr")
    ICONS["preferences-desktop-display-symbolic"] = Icon(DISPLAY)
    ICONS["ember-quick-settings-symbolic"] = Icon(SWITCHES)
    ICONS["preferences-system-symbolic"] = ICONS["preferences-other-symbolic"] = Icon(GEAR)
    add(CAMERA, "camera-photo")
    add(VIDEO, "camera-on", "camera-ready", "camera-video", "camera-web")
    add(slashed(VIDEO), "camera-off")
    add(CLOSE, "window-close")
    add(u(ring(11, 11, 7.5), line((5.7, 5.7), (16.3, 16.3))), "dialog-cancel")
    add(MINIMIZE, "window-minimize")
    add(MAXIMIZE, "window-maximize")
    add(RESTORE, "window-restore")
    add(ABOVE, "window-keep-above")
    add(turn(ABOVE, 180), "window-keep-below")
    add(SHADE, "window-shade")
    add(u(line((5, 4), (17, 4)), line((6, 10), (11, 15), (16, 10))), "window-unshade")
    add(PIN, "window-pin")
    add(slashed(mirror(PIN)), "window-unpin")
    add(CORNERS, "view-fullscreen")
    add(CORNERS_IN, "view-restore")
    ICONS["user-desktop-symbolic"] = Icon(DESKTOP)
    # arrows
    double = u(line((5.5, 10.5), (11, 5), (16.5, 10.5)), line((5.5, 17), (11, 11.5), (16.5, 17)))
    for deg, arrow, go in ((0, "up", "up"), (90, "right", "next"), (180, "down", "down"), (270, "left", "previous")):
        add(turn(CHEVRON, deg), f"arrow-{arrow}", f"go-{go}", rtl=deg in (90, 270))
        # the tray's "more icons" button asks for the plain arrow-up and arrow-down: put those on a tile
        if arrow in ("up", "down"):
            small = affinity.scale(turn(CHEVRON, deg), .72, .72, origin=(11, 11))
            tile = box(2.5, 2.5, 19.5, 19.5, 5)
            ICONS[f"arrow-{arrow}"] = Icon((tile - small, .26, "Text"), small)
        add(turn(double, deg), f"arrow-{arrow}-double")
    # media
    add(PLAY, "media-playback-start", "media-playback-playing")
    add(PAUSE, "media-playback-pause", "media-playback-paused")
    add(STOP, "media-playback-stop", "media-playback-stopped")
    add(SKIP, "media-skip-forward")
    add(mirror(SKIP), "media-skip-backward")
    add(SEEK, "media-seek-forward")
    add(mirror(SEEK), "media-seek-backward")


# ------------------------------------------------------------ output
COLORS = {"Text": "#232629", "NeutralText": "#f67400", "NegativeText": "#da4453"}


def num(v):
    return f"{v:.2f}".rstrip("0").rstrip(".").replace("-0.", "-.").removeprefix("0") or "0"


def path(shape):
    shape = shape.simplify(.006)
    parts = shape.geoms if isinstance(shape, MultiPolygon) else [shape]
    d = ""
    for p in parts:
        for r in (p.exterior, *p.interiors):
            d += "M" + "L".join(f"{num(x)} {num(y)}" for x, y in list(r.coords)[:-1]) + "z"
    return d


def svg(icon, size):
    # 24 and up get a margin, so big buttons do not look heavier than the tray
    view = {24: "-1 -1 24 24", 32: "-2.5 -2.5 27 27"}.get(size, "0 0 22 22")
    layers = [l for l in icon.layers if not l[0].is_empty]
    used = sorted({c for _, _, c in layers})
    css = "".join(f".ColorScheme-{c}{{color:{COLORS[c]};}}" for c in used)
    body = "".join(f'<path class="ColorScheme-{c}" fill="currentColor" fill-rule="evenodd"'
                   f'{"" if o == 1 else f" opacity={chr(34)}{o}{chr(34)}"} d="{path(s)}"/>\n' for s, o, c in layers)
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{view}" width="{size}" height="{size}">\n'
            f'<style id="current-color-scheme" type="text/css">{css}</style>\n{body}</svg>\n')


def main():
    names()
    import tiles   # names that are colored tiles instead
    for name in tiles.MONO:
        ICONS[f"ember-{name}"] = ICONS[name + "-symbolic"] if name + "-symbolic" in ICONS else ICONS[name]
    for name, (icon, _) in tiles.SET.items():   # a one-color version of every tile
        if not name.endswith("-symbolic"):
            ICONS.setdefault(name + "-symbolic", icon)
    out = THEME / "system"
    shutil.rmtree(out, ignore_errors=True)
    # Headphones and a few others also have big colored pictures. Those stay.
    colored = {p.stem for p in THEME.glob("*/64/*.svg")} | {p.stem for p in THEME.glob("64x64/*/*.png")}
    for size in (16, 22, 24, 32):
        (out / str(size)).mkdir(parents=True)
        first = {}
        for name, icon in ICONS.items():
            if name in tiles.SET or size == 32 and name in colored:
                continue
            text, file = svg(icon, size), out / str(size) / f"{name}.svg"
            if text in first:
                file.symlink_to(first[text])
            else:
                file.write_text(text)
                first[text] = file.name
    for size in (16, 22, 24):
        for scale in (2, 3):
            (out / f"{size}@{scale}x").symlink_to(str(size))
    print(f"drew {len(ICONS)} names")


if __name__ == "__main__":
    main()
