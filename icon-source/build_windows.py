#!/usr/bin/env python3
"""Makes the Ember window frames: title bar, shadow, and minimize, maximize and close.

    python3 icon-source/build_windows.py

Needs Python packages pillow and numpy. Writes aurorae/themes/EmberDark and EmberLight.
"""
import base64
import io
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "aurorae" / "themes"
PAD, R = 36, 10                 # room for the shadow, corner radius
C = PAD + R + 2                 # corner piece
MODES = {"EmberDark": dict(bar="#1c1e23", text="242,243,245", faint="182,187,197", ink="#f2f3f5", edge="#3b3e47", shade=(.62, .40), hover=".13", down=".22"),
         "EmberLight": dict(bar="#f5f6f8", text="31,33,37", faint="86,91,100", ink="#1f2125", edge="#c3c7cf", shade=(.34, .20), hover=".09", down=".16")}


def shadow(strength):
    """A soft shadow, a bit lower than the window. Nothing is drawn under the window itself."""
    n = 2 * C + 200
    a = np.zeros((n, n), "float32"); a[PAD:n - PAD, PAD:n - PAD] = 1
    im = Image.fromarray((a * 255).astype("uint8"))
    far = np.asarray(Image.fromarray(np.roll(np.asarray(im), 6, 0)).filter(ImageFilter.GaussianBlur(11)), "float32") / 255
    near = np.asarray(Image.fromarray(np.roll(np.asarray(im), 1, 0)).filter(ImageFilter.GaussianBlur(3)), "float32") / 255
    s = np.clip(far * strength * .8 + near * strength * .35, 0, 1)
    edge = np.minimum.reduce([np.arange(n)[None].repeat(n, 0), np.arange(n)[:, None].repeat(n, 1), np.arange(n)[None, ::-1].repeat(n, 0), np.arange(n)[::-1, None].repeat(n, 1)])
    s *= np.clip(edge / 8, 0, 1)   # reaches zero at the outside
    px = np.zeros((n, n, 4), "uint8"); px[..., 3] = (s * 255 + .5).astype("uint8")
    return px


def picture(px, x, y):
    f = io.BytesIO(); Image.fromarray(px, "RGBA").save(f, "PNG")
    return f'<image x="{x}" y="{y}" width="{px.shape[1]}" height="{px.shape[0]}" preserveAspectRatio="none" xlink:href="data:image/png;base64,{base64.b64encode(f.getvalue()).decode()}"/>'


def frame(prefix, m, strength, oy):
    px, n, mid = shadow(strength), 2 * C + 200, C + 100
    bar, edge, M, T = m["bar"], m["edge"], 8, 2 * C + 8
    a, b = PAD, PAD + R
    def piece(name, sx, sy, w, h, x, y, art):
        y += oy
        return (f'<g id="{prefix}-{name}"><rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#000" fill-opacity="0"/>'
                f'{picture(px[sy:sy + h, sx:sx + w], x, y)}<g transform="translate({x} {y})">{art}</g></g>')
    o = a - 1                    # the thin outline sits just outside the window
    top = lambda flip: (f'<g transform="translate({C} 0) scale(-1 1)">' if flip else "<g>") + (
        f'<path d="M{o} {C}V{b}A{R + 1} {R + 1} 0 0 1 {b} {o}H{C}V{C}Z" fill="{edge}"/><path d="M{a} {C}V{b}A{R} {R} 0 0 1 {b} {a}H{C}V{C}Z" fill="{bar}"/></g>')
    low = lambda flip: (f'<g transform="translate({C} 0) scale(-1 1)">' if flip else "<g>") + (
        f'<path d="M{o} 0H{C}V{C - o}H{o}Z" fill="{edge}"/><path d="M{a} 0H{C}V{C - a}H{a}Z" fill="{bar}"/></g>')
    rect = lambda x, y, w, h, f: f'<path d="M{x} {y}h{w}v{h}h-{w}z" fill="{f}"/>'
    return "".join([
        piece("topleft", 0, 0, C, C, 0, 0, top(0)),
        piece("top", mid, 0, M, C, C, 0, rect(0, o, M, C - o, edge) + rect(0, a, M, C - a, bar)),
        piece("topright", n - C, 0, C, C, C + M, 0, top(1)),
        piece("left", 0, mid, C, M, 0, C, rect(o, 0, C - o, M, edge) + rect(a, 0, C - a, M, bar)),
        f'<path id="{prefix}-center" d="M{C} {C + oy}h{M}v{M}h-{M}z" fill="{bar}"/>',
        piece("right", n - C, mid, C, M, C + M, C, rect(0, 0, C - o, M, edge) + rect(0, 0, C - a, M, bar)),
        piece("bottomleft", 0, n - C, C, C, 0, C + M, low(0)),
        piece("bottom", mid, n - C, M, C, C, C + M, rect(0, 0, M, C - o, edge) + rect(0, 0, M, C - a, bar)),
        piece("bottomright", n - C, n - C, C, C, C + M, C + M, low(1)),
    ]), T


def decoration(m):
    a, h = frame("decoration", m, m["shade"][0], 0)
    b, _ = frame("decoration-inactive", m, m["shade"][1], h + 10)
    x = 2 * h + 20
    flat = "".join(f'<path id="decoration-maximized{s}-center" d="M{i * 20} {x}h16v16h-16z" fill="{m["bar"]}"/>' for i, s in enumerate(("", "-inactive")))
    return f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{h}" height="{x + 20}" viewBox="0 0 {h} {x + 20}">{a}{b}{flat}</svg>\n'


# drawn in the middle of a 34 x 26 button
BW, BH = 34, 26
def strokes(d, w=1.5):
    return lambda c, o: f'<path d="{d}" fill="none" stroke="{c}" stroke-opacity="{o}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'


GLYPHS = {
    "minimize": strokes("M12 13H22"),
    "maximize": strokes("M14 8H20A2 2 0 0 1 22 10V16A2 2 0 0 1 20 18H14A2 2 0 0 1 12 16V10A2 2 0 0 1 14 8Z"),
    "restore": strokes("M13.5 10.5H18A1.5 1.5 0 0 1 19.5 12V16.5A1.5 1.5 0 0 1 18 18H13.5A1.5 1.5 0 0 1 12 16.5V12A1.5 1.5 0 0 1 13.5 10.5ZM15 8H20A2 2 0 0 1 22 10V15"),
    "close": strokes("M12.4 8.4L21.6 17.6M21.6 8.4L12.4 17.6"),
    "help": lambda c, o: strokes("M14.4 10.6A2.7 2.7 0 1 1 18.3 13Q17 13.7 17 15")(c, o) + f'<circle cx="17" cy="18" r="1.05" fill="{c}" fill-opacity="{o}"/>',
    "alldesktops": lambda c, o: f'<circle cx="17" cy="13" r="3.2" fill="{c}" fill-opacity="{o}"/>',
    "keepabove": strokes("M12 8.5H22M17 18V12M14.2 14.6L17 11.8L19.8 14.6"),
    "keepbelow": strokes("M12 17.5H22M17 8V14M14.2 11.4L17 14.2L19.8 11.4"),
    "shade": strokes("M12 9H22M14 13.5L17 16.5L20 13.5"),
    "appmenu": strokes("M12 9H22M12 13H22M12 17H22"),
}


def button(name, m):
    out = ""
    for i, (state, ink, seen, back, strong) in enumerate((
            ("active", m["ink"], .92, None, 0), ("inactive", m["ink"], .5, None, 0),
            ("hover", "#fff" if name == "close" else m["ink"], 1, "#e0443e" if name == "close" else m["ink"], "1" if name == "close" else m["hover"]),
            ("hover-inactive", "#fff" if name == "close" else m["ink"], 1, "#e0443e" if name == "close" else m["ink"], "1" if name == "close" else m["hover"]),
            ("pressed", "#fff" if name == "close" else m["ink"], 1, "#b9322d" if name == "close" else m["ink"], "1" if name == "close" else m["down"]),
            ("deactivated", m["ink"], .28, None, 0), ("deactivated-inactive", m["ink"], .2, None, 0))):
        bg = f'<rect width="{BW}" height="{BH}" rx="7" fill="{back}" fill-opacity="{strong}"/>' if back else ""
        out += f'<g id="{state}-center" transform="translate(0 {i * (BH + 4)})"><path d="M0 0H{BW}V{BH}H0Z" fill="#000" fill-opacity="0"/>{bg}{GLYPHS[name](ink, seen)}</g>'
    h = 7 * (BH + 4)
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{BW}" height="{h}" viewBox="0 0 {BW} {h}">{out}</svg>\n'


def main():
    for name, m in MODES.items():
        d = OUT / name
        d.mkdir(parents=True, exist_ok=True)
        (d / "decoration.svg").write_text(decoration(m))
        for g in GLYPHS:
            (d / f"{g}.svg").write_text(button(g, m))
        (d / "metadata.json").write_text(json.dumps({"KPlugin": {"Id": name, "Name": name.replace("Ember", "Ember "), "Description": "Flat title bar with plain minimize, maximize and close buttons",
                                                     "Authors": [{"Name": "Chris Lane Jones"}], "License": "MIT", "Version": "1.0"}}, indent=2) + "\n")
        (d / "metadata.desktop").write_text(f"[Desktop Entry]\nName={name.replace('Ember', 'Ember ')}\nX-KDE-PluginInfo-Name={name}\nX-KDE-PluginInfo-Author=Chris Lane Jones\nX-KDE-PluginInfo-License=MIT\n")
        (d / f"{name}rc").write_text(f"""[General]
ActiveTextColor={m['text']},255
InactiveTextColor={m['faint']},255
TitleAlignment=Center
TitleVerticalAlignment=Center
UseTextShadow=false
Animation=90

[Layout]
BorderLeft=0
BorderRight=0
BorderBottom=0
TitleEdgeTop=4
TitleEdgeBottom=4
TitleEdgeLeft=8
TitleEdgeRight=6
TitleEdgeTopMaximized=4
TitleEdgeBottomMaximized=4
TitleEdgeLeftMaximized=8
TitleEdgeRightMaximized=6
TitleBorderLeft=8
TitleBorderRight=8
TitleHeight={BH}
ButtonWidth={BW}
ButtonWidthMenu=22
ButtonHeight={BH}
ButtonSpacing=2
ButtonMarginTop=0
ExplicitButtonSpacer=8
PaddingTop={PAD}
PaddingBottom={PAD}
PaddingLeft={PAD}
PaddingRight={PAD}
""")
        print("made", name)


if __name__ == "__main__":
    main()
