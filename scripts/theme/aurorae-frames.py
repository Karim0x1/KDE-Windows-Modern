#!/usr/bin/env python3
"""Generate the Aurorae window decoration's SVGs for both variants.

Windows 10's title bar, measured in a Windows 10 22H2 VM at 100% (dark:
File Explorer in dark app mode; light: Notepad, Settings):

  * a 1 px border all round, translucent so it tints what lies behind.
    Windows draws it over the window's own shadow; KWin draws no shadow
    under a window, so these values have the shadow folded in (Notepad
    measured against the same screen without it):
    dark rgba(58,58,58,.67) active / rgba(80,80,80,.49) inactive,
    light rgba(38,38,38,.66) / rgba(86,86,86,.50);
  * a soft shadow, reaching 17 px left, 16 up, 21 right and 22 down
    (active; less inactive), in scripts/theme/win10-shadow.json, measured
    pixel by pixel. Aurorae turns what the frame draws in the theme's
    padding into the window's KWin shadow;
  * a 29 px caption under the top border: #000000 active / #2B2B2B
    inactive (dark), #FFFFFF either way (light);
  * caption buttons 46 x 29 px; hovered or pressed, all but their first
    column is lit: white (dark) or black (light) at 10% / 20%, close
    #E81123 / #F1707A with a white glyph;
  * 10 px glyphs drawn with a 1 px line: white / #808080 inactive (dark),
    black / #999999 inactive (light). Maximize is a square at x 18-27,
    y 9-18 of the button; minimize a line one pixel further right, on
    row 14; restore two 8 px squares; close a cross over the square's box,
    antialiased as Windows draws it (CLOSE_COVERAGE).

The title text colour and every size are in the theme's *auroraerc
(TitleEdgeTop=1 under the border, TitleHeight=ButtonHeight=29, 16 px app
icon 9 px from the window's edge, title at 30 px, Padding* = the shadow).

The frame (decoration.svg) is made of pixel images, one per frame piece
and state, so every shadow pixel is Windows 10's. KSvg draws a corner at
the size of the edges beside it; the corners reach the caption's height
down the sides and ALONG px along the top and bottom, inside the window
where the client hides them, so they hold the shadow's fade near a corner.

Buttons Windows 10 does not have (keep above/below, shade, help, on all
desktops, exclude from capture) keep the glyph drawn in their own SVG and
get the same frames and colours.

Each state of a button is a "<state>-center" element spanning the whole
46 x 29 canvas (an invisible rect sets the extent), so Aurorae scales it
1:1 and glyphs land on whole pixels. Aurorae's states: active, inactive,
hover, hover-inactive, pressed, pressed-inactive, deactivated,
deactivated-inactive.

verify-all.sh fails if a generated file was edited by hand. The variant
comes from the directory's name.

Usage: scripts/theme/aurorae-frames.py aurorae/windows-modern-*-aurorae
"""
import base64
import json
import pathlib
import re
import struct
import sys
import zlib

W, H = 46, 29                       # a caption button
CAPTION = 29                        # caption rows under the top border

VARIANTS = {
    "dark": {
        "caption": ("#000000", "#2B2B2B"),
        "border": ((58, 0.67), (80, 0.49)),
        "glyph": ("#FFFFFF", "#808080"),
        "lit": "#FFFFFF",
    },
    "light": {
        "caption": ("#FFFFFF", "#FFFFFF"),
        "border": ((38, 0.66), (86, 0.50)),
        "glyph": ("#000000", "#999999"),
        "lit": "#000000",
    },
}
CLOSE_HOVER, CLOSE_PRESSED = "#E81123", "#F1707A"
HOVER, PRESSED = 0.10, 0.20
DEACTIVATED = 0.30                  # a disabled button's glyph, of the normal glyph colour

# The shadow: how far it reaches past each edge (the theme's Padding*), and
# how far the corner pieces reach along an edge (its fade near a corner).
SHADOW = json.loads(pathlib.Path(__file__).with_name("win10-shadow.json").read_text())
PAD = {"left": 17, "top": 16, "right": 21, "bottom": 22}
ALONG = 16
PATCH_OUT = 24                      # win10-shadow.json: corner px outside the window

# Glyphs in the 46 x 29 canvas, as (fill) rects on whole pixels.
GLYPHS = {
    "minimize": [(19, 14, 10, 1)],
    "maximize": [(18, 9, 10, 1), (18, 18, 10, 1), (18, 10, 1, 8), (27, 10, 1, 8)],
    "restore": [
        (18, 11, 8, 1), (18, 18, 8, 1), (18, 12, 1, 6), (25, 12, 1, 6),      # front
        (20, 9, 8, 1), (20, 10, 1, 1), (27, 10, 1, 7), (26, 16, 1, 1),       # back
    ],
    "close": None,                  # CLOSE_COVERAGE
}
# The close cross, 10 x 10 px at x 18, y 9, as Windows 10 antialiases it:
# coverage of the diagonals' pixels, of the pixels beside them, and of the
# four ends. A glyph lighter than its background (white on black or red)
# is drawn bolder than a dark one on white.
CLOSE_COVERAGE = {"light-on-dark": (0.973, 0.37, 0.79), "dark-on-light": (0.973, 0.20, 1.0)}
OTHER_BUTTONS = ("alldesktops", "keepabove", "keepbelow", "shade", "help", "excludefromcapture")


def luminance(colour):
    r, g, b = (int(colour[i:i + 2], 16) for i in (1, 3, 5))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def mix(top, alpha, below):
    """top laid at alpha over below, as #RRGGBB."""
    return "#" + "".join(f"{round(int(top[i:i + 2], 16) * alpha + int(below[i:i + 2], 16) * (1 - alpha)):02X}"
                         for i in (1, 3, 5))


def close_cross(colour, background, opacity):
    core, side, end = CLOSE_COVERAGE["light-on-dark" if luminance(colour) > luminance(background)
                                     else "dark-on-light"]
    rects = []
    for j in range(10):
        for i in range(10):
            if i in (0, 9) and j in (0, 9):
                a = end
            elif i == j or i + j == 9:
                a = core
            elif abs(i - j) == 1 or abs(i + j - 9) == 1:
                a = side
            else:
                continue
            rects.append(f'<rect x="{18 + i}" y="{9 + j}" width="1" height="1" fill="{colour}" '
                         f'opacity="{a * opacity:.3g}"/>')
    return "".join(rects)


def glyph_svg(name, colour, background, opacity=1.0, original=None):
    if original is not None:        # a button's own drawing, recoloured
        body = re.sub(r"#(?:ffffff|FFFFFF|fff)\b", colour, original)
        return f'<g opacity="{opacity:g}" transform="translate(0,-0.5)">{body}</g>'
    if name == "close":
        return close_cross(colour, background, opacity)
    return "".join(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{colour}" opacity="{opacity:g}"/>'
                   for x, y, w, h in GLYPHS[name])


def button_svg(name, v, original=None):
    lit = v["lit"]
    close = name == "close"
    out = ['<?xml version="1.0" encoding="UTF-8"?>',
           '<!-- Generated by scripts/theme/aurorae-frames.py: do not edit. -->',
           f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">']
    for state in ("active", "inactive", "hover", "hover-inactive", "pressed", "pressed-inactive",
                  "deactivated", "deactivated-inactive"):
        inactive = state.endswith("inactive")
        base = state.split("-")[0]
        glyph = v["glyph"][1 if inactive else 0]
        background = v["caption"][1 if inactive else 0]
        parts = [f'<rect x="0" y="0" width="{W}" height="{H}" fill="#000000" opacity="0.003"/>']
        if base in ("hover", "pressed"):
            if close:
                background = CLOSE_HOVER if base == "hover" else CLOSE_PRESSED
                parts.append(f'<rect x="1" y="0" width="{W - 1}" height="{H}" fill="{background}"/>')
                glyph = "#FFFFFF"
            else:
                alpha = HOVER if base == "hover" else PRESSED
                parts.append(f'<rect x="1" y="0" width="{W - 1}" height="{H}" fill="{lit}" opacity="{alpha:g}"/>')
                background = mix(lit, alpha, background)
        opacity = DEACTIVATED if base == "deactivated" else 1.0
        parts.append(glyph_svg(name, glyph, background, opacity, original))
        out.append(f'  <g id="{state}-center">{"".join(parts)}</g>')
    out.append("</svg>")
    return "\n".join(out) + "\n"


def png(width, height, pixels):
    """An RGBA PNG (pixels: rows of (r, g, b, a) tuples, 0-255), as a data URI."""
    raw = b"".join(b"\0" + bytes(c for px in row for c in px) for row in pixels)

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    data = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))
    return "data:image/png;base64," + base64.b64encode(data).decode()


def shadow_alpha(state, corner, wx, wy):
    """The shadow's alpha at a pixel outside the window, near corner ("tl"...).

    wx, wy: px from the window's outermost column / row on that corner's
    sides, positive outward, zero or negative inside along the edge.
    """
    data = SHADOW[state]
    horiz = "left" if corner[1] == "l" else "right"
    vert = "top" if corner[0] == "t" else "bottom"
    if wx <= 0 and wy <= 0:
        return None                                   # the window
    if wy <= 0 and wy <= -ALONG:
        return data["profiles"][horiz][wx - 1]        # beside an edge, past the corner's fade
    if wx <= 0 and wx <= -ALONG:
        return data["profiles"][vert][wy - 1]
    # The measured corner: [row][column] from its top-left, PATCH_OUT px outside.
    row = PATCH_OUT - wy if vert == "top" else ALONG - 1 + wy
    col = PATCH_OUT - wx if horiz == "left" else ALONG - 1 + wx
    return data["corners"][corner][row][col]


def frame_piece(state, v, piece):
    """Pixels of one frame piece: shadow outside, border, caption inside."""
    i_state = 0 if state == "active" else 1
    border_grey, border_alpha = v["border"][i_state]
    border = (border_grey, border_grey, border_grey, round(border_alpha * 255))
    caption = v["caption"][i_state]
    caption = tuple(int(caption[i:i + 2], 16) for i in (1, 3, 5)) + (255,)
    clear = (0, 0, 0, 0)
    lw, rw = PAD["left"] + 1 + ALONG, PAD["right"] + 1 + ALONG
    th, bh = PAD["top"] + 1 + CAPTION, PAD["bottom"] + 1 + ALONG
    width = {"topleft": lw, "left": lw, "bottomleft": lw, "topright": rw, "right": rw,
             "bottomright": rw}.get(piece, 1)
    height = {"topleft": th, "top": th, "topright": th, "bottomleft": bh, "bottom": bh,
              "bottomright": bh}.get(piece, 1)
    if piece == "center":
        return 1, 1, [[caption]]
    rows = []
    for y in range(height):
        row = []
        for x in range(width):
            # Outward distances from the window's edges on this piece's sides.
            wx = (PAD["left"] - x if "left" in piece else
                  x - (width - 1 - PAD["right"]) if "right" in piece else -ALONG)
            wy = (PAD["top"] - y if "top" in piece else
                  y - (height - 1 - PAD["bottom"]) if "bottom" in piece else -ALONG)
            if wx > 0 or wy > 0:
                corner = ("b" if "bottom" in piece else "t") + ("r" if "right" in piece else "l")
                a = shadow_alpha(state, corner, wx, wy)
                row.append((0, 0, 0, round(a * 255)))
            elif wx == 0 or wy == 0:
                row.append(border)
            elif "top" in piece:
                row.append(caption)           # caption rows (the rest of a top piece)
            else:
                row.append(clear)             # under the client
        rows.append(row)
    return width, height, rows


def decoration_svg(v):
    """The frame, as pixel images: shadow, 1 px border, caption colour."""
    pieces = ("topleft", "top", "topright", "left", "center", "right", "bottomleft", "bottom", "bottomright")
    images, x = [], 0
    for state, prefix in (("active", "decoration"), ("inactive", "decoration-inactive")):
        for piece in pieces:
            w, h, rows = frame_piece(state, v, piece)
            images.append(f'  <image id="{prefix}-{piece}" x="{x}" y="0" width="{w}" height="{h}" '
                          f'preserveAspectRatio="none" xlink:href="{png(w, h, rows)}"/>')
            x += w + 2
    return "\n".join(['<?xml version="1.0" encoding="UTF-8"?>',
                      '<!-- Generated by scripts/theme/aurorae-frames.py: do not edit. -->',
                      f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{x}" height="{PAD["top"] + 1 + CAPTION}" '
                      f'viewBox="0 0 {x} {PAD["top"] + 1 + CAPTION}">', *images, "</svg>"]) + "\n"


def original_glyph(path):
    """The drawing in a button SVG's "active-center", without its invisible extent rects."""
    text = path.read_text()
    m = re.search(r'<g id="active-center">(.*?)</g>\s*(?=<g id=|</svg>)', text, re.S)
    if not m:
        sys.exit(f"{path}: no active-center element")
    body = m.group(1)
    body = re.sub(r'<rect[^>]*opacity[:=]"?0\.003[^>]*/>', "", body)
    body = re.sub(r"<!--.*?-->", "", body, flags=re.S)
    return re.sub(r"\s+", " ", body).strip()


def main(dirs):
    for d in map(pathlib.Path, dirs):
        variant = "dark" if "dark" in d.name else "light" if "light" in d.name else None
        if variant is None:
            sys.exit(f"{d}: cannot tell dark from light by the name")
        v = VARIANTS[variant]
        # Read the other buttons' drawings first: a regenerated file keeps them.
        originals = {}
        for name in OTHER_BUTTONS:
            p = d / f"{name}.svg"
            text = p.read_text()
            m = re.search(r"<!-- glyph: (.*?) -->", text, re.S)
            originals[name] = m.group(1) if m else original_glyph(p)
        (d / "decoration.svg").write_text(decoration_svg(v))
        for name in GLYPHS:
            (d / f"{name}.svg").write_text(button_svg(name, v))
        for name, glyph in originals.items():
            svg = button_svg(name, v, glyph)
            # Keep the source drawing (white) so the next run starts from it.
            svg = svg.replace("<svg ", f"<!-- glyph: {glyph} -->\n<svg ", 1)
            (d / f"{name}.svg").write_text(svg)
        print(f"{d}: {variant}")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1:])
