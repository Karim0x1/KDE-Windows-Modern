#!/usr/bin/env python3
"""Windows 10's desktop-app controls in the Windows Modern Kvantum theme.

Usage: scripts/theme/kvantum.py [KVANTUM_DIR]   (default: Kvantum/Windows-modern)
Check: tests/kvantum/render.py OUT_DIR   (renders the controls in every state)

Kvantum draws a control from SVG elements named <element>-<state> (the
interior) and <element>-<state>-<part> (the frame: top, bottom, left,
right and the four corners), states being normal, focused (hovered),
pressed, toggled and disabled. This script removes those elements for the
controls it knows and appends its own, drawn on whole pixels, then sets the
matching keys in the .kvconfig files; the rest of the theme is untouched.

Light: Windows 10's Win32 controls, measured in a Windows 10 VM at 100%
(Folder Options and a folder's Properties, 2026-12-06):

  button, combo   1 px #ADADAD border, #E1E1E1 fill
    hovered       accent border, accent 10% over white (#E5F1FB)
    pressed       accent darkened 30% (#005499), accent 20% over white (#CCE4F7)
    disabled      #BFBFBF border, #CCCCCC fill
  default button  a 2 px accent border (lit like the others when hovered)
  text field      1 px #7A7A7A border, white fill; focused, the accent
                  (Windows 10's Edit; its read-only field has #CCCCCC)

  check box, radio 13 px, a 1 px #333333 outline on white, the mark (a
                  check, a 7 px square for "partly", a 7 px dot) in the
                  outline's colour; hovered #0078D7; disabled #CCCCCC
                  (pressed, #005499 on #CCE4F7: Kvantum has no such
                  state). The outline, check and dot are Windows' own
                  pixels (their antialiasing kept as opacity).
  tabs, scroll bars, progress bars, menus: see their sections below.

Windows 10 darkens a hovered text field's border (#171717); Kvantum draws
a line edit only at rest or focused, so ours has no hover.

Dark: Windows 10 has no dark Win32 controls (Explorer's dark mode leaves
dialogs light). The dark variant keeps the same rules over dark colours:
Explorer's dark text field (1 px #535353 border on #191919, measured), and
buttons filled #333333 (WinUI's dark button), lit by the accent the same way.
"""
import pathlib
import re
import sys
import xml.etree.ElementTree as ET

SVG_NS = "http://www.w3.org/2000/svg"
XLINK_NS = "http://www.w3.org/1999/xlink"
ET.register_namespace("", SVG_NS)
ET.register_namespace("xlink", XLINK_NS)
for prefix, uri in (("inkscape", "http://www.inkscape.org/namespaces/inkscape"),
                    ("sodipodi", "http://sodipodi.sourceforge.net/DTD/sodipodi-0.dtd"),
                    ("rdf", "http://www.w3.org/1999/02/22-rdf-syntax-ns#"),
                    ("cc", "http://creativecommons.org/ns#"), ("dc", "http://purl.org/dc/elements/1.1/")):
    ET.register_namespace(prefix, uri)

ACCENT = (0x00, 0x78, 0xD7)
STATES = ("normal", "focused", "pressed", "toggled", "disabled")
PARTS = ("top", "bottom", "left", "right", "topleft", "topright", "bottomleft", "bottomright")


def hexc(rgb):
    return "#%02X%02X%02X" % tuple(round(c) for c in rgb)


def rgb(colour):
    """"#RRGGBB" -> (r, g, b)."""
    return tuple(int(colour[i:i + 2], 16) for i in (1, 3, 5))


def over(rgb, alpha, base):
    """`rgb` at `alpha` over `base`."""
    return tuple(b + (c - b) * alpha for c, b in zip(rgb, base))


def darker(rgb, f):
    return tuple(c * (1 - f) for c in rgb)


WHITE = (255, 255, 255)

# Per variant: element -> state -> (border, fill). Kvantum draws "normal"
# for a state an element lacks.
LIGHT_BUTTON = {
    "normal": ("#ADADAD", "#E1E1E1"),
    "focused": (hexc(ACCENT), hexc(over(ACCENT, 0.10, WHITE))),
    "pressed": (hexc(darker(ACCENT, 0.30)), hexc(over(ACCENT, 0.20, WHITE))),
    "toggled": (hexc(darker(ACCENT, 0.30)), hexc(over(ACCENT, 0.20, WHITE))),
    "disabled": ("#BFBFBF", "#CCCCCC"),
}
DARK_FILL = (0x33, 0x33, 0x33)
DARK_BUTTON = {
    "normal": ("#535353", hexc(DARK_FILL)),
    "focused": (hexc(ACCENT), hexc(over(ACCENT, 0.10 * 2, DARK_FILL))),
    "pressed": (hexc(over(WHITE, 0.30, ACCENT)), hexc(over(ACCENT, 0.20 * 2, DARK_FILL))),
    "toggled": (hexc(over(WHITE, 0.30, ACCENT)), hexc(over(ACCENT, 0.20 * 2, DARK_FILL))),
    "disabled": ("#3F3F3F", "#2B2B2B"),
}
LIGHT_FIELD = {
    "normal": ("#7A7A7A", "#FFFFFF"),
    "focused": (hexc(ACCENT), "#FFFFFF"),
    "disabled": ("#CCCCCC", "#FFFFFF"),
}
DARK_FIELD = {
    "normal": ("#535353", "#191919"),
    "focused": (hexc(ACCENT), "#191919"),
    "disabled": ("#3F3F3F", "#191919"),
}

VARIANTS = {
    "Windows-modern": {"button": LIGHT_BUTTON, "combo": LIGHT_BUTTON, "lineedit": LIGHT_FIELD},
    "Windows-modernDark": {"button": DARK_BUTTON, "combo": DARK_BUTTON, "lineedit": DARK_FIELD},
}
# Frame width per element. Windows 10's default button has a 2 px accent
# border; Kvantum draws it with the button's frame, so buttons (and combos,
# which look the same) get 2 px frames: the border and a pixel of fill.
WIDTH = {"button": 2, "combo": 2, "lineedit": 1}
CELL = 4          # the size an element is drawn at in the file (Kvantum stretches)
ORIGIN_X = 2000   # new elements are drawn right of the old artwork


# Check boxes and radio buttons: state -> (outline and mark, fill). Kvantum
# draws a held one hovered: it has no pressed check box or radio.
LIGHT_CHECK = {
    "normal": ("#333333", "#FFFFFF"),
    "focused": (hexc(ACCENT), "#FFFFFF"),
    "disabled": ("#CCCCCC", "#FFFFFF"),
}
DARK_CHECK = {
    "normal": ("#CCCCCC", "#191919"),
    "focused": (hexc(over(WHITE, 0.30, ACCENT)), "#191919"),
    "disabled": ("#5A5A5A", "#191919"),
}
CHECKS = {"Windows-modern": LIGHT_CHECK, "Windows-modernDark": DARK_CHECK}
CHECK_SIZE = 13

# Windows 10's marks, measured at 100% (Folder Options): each pixel's
# opacity of the outline colour (see _alpha), the radio's symmetrised.
RADIO_RING = """
...268X862...
..5731.1375..
.55.......55.
27.........72
63.........36
90.........09
X...........X
90.........09
63.........36
27.........72
.55.......55.
..5731.1375..
...268X862...
"""
RADIO_DOT = """
.38X83.
3XXXXX3
8XXXXX8
XXXXXXX
8XXXXX8
3XXXXX3
.38X83.
"""
CHECK_MARK = """
........183
.......187.
......187..
381..187...
.781187....
..7887.....
...77......
"""


def _alpha(art):
    """Opacity per pixel: "." 0, a digit d (d + 0.5) / 10, "X" 1."""
    rows = [r for r in art.strip("\n").split("\n")]
    return [[0 if ch == "." else 1 if ch == "X" else (int(ch) + 0.5) / 10 for ch in row] for row in rows]


def pixels(g, art, x0, y0, colour):
    for y, row in enumerate(_alpha(art)):
        for x, a in enumerate(row):
            if a:
                ET.SubElement(g, f"{{{SVG_NS}}}rect", x=str(x0 + x), y=str(y0 + y), width="1", height="1",
                              fill=colour, opacity=f"{a:g}")


def add_indicator(root, ident, kind, mark, colour, fill, x0, y0):
    """A 13 px check box or radio button; `mark` None, "check", "partly" or "dot"."""
    g = ET.SubElement(root, f"{{{SVG_NS}}}g", id=ident)
    n = CHECK_SIZE
    ET.SubElement(g, f"{{{SVG_NS}}}rect", x=str(x0), y=str(y0), width=str(n), height=str(n), fill="#000", opacity="0")
    if kind == "checkbox":
        ET.SubElement(g, f"{{{SVG_NS}}}rect", x=str(x0 + 1), y=str(y0 + 1), width=str(n - 2), height=str(n - 2), fill=fill)
        ET.SubElement(g, f"{{{SVG_NS}}}path", fill=colour, d=f"M{x0},{y0}h{n}v{n}h-{n}z M{x0 + 1},{y0 + 1}v{n - 2}h{n - 2}v-{n - 2}z")
        if mark == "check":
            pixels(g, CHECK_MARK, x0 + 1, y0 + 3, colour)
        elif mark == "partly":
            ET.SubElement(g, f"{{{SVG_NS}}}rect", x=str(x0 + 3), y=str(y0 + 3), width="7", height="7", fill=colour)
    else:
        ET.SubElement(g, f"{{{SVG_NS}}}circle", cx=str(x0 + n / 2), cy=str(y0 + n / 2), r="5.6", fill=fill)
        pixels(g, RADIO_RING, x0, y0, colour)
        if mark == "dot":
            pixels(g, RADIO_DOT, x0 + 3, y0 + 3, colour)


INDICATORS = (("checkbox", "checkbox", None), ("checkbox-checked", "checkbox", "check"),
              ("checkbox-tristate", "checkbox", "partly"), ("radio", "radio", None),
              ("radio-checked", "radio", "dot"))


def element_ids(element):
    states = "|".join(STATES)
    parts = "|".join(PARTS)
    return re.compile(rf"^{element}-({states})(-({parts}))?$")


def remove(root, pattern):
    removed = 0
    for parent in root.iter():
        for child in list(parent):
            if pattern.match(child.get("id", "")):
                parent.remove(child)
                removed += 1
    return removed


def rect(parent, ident, x, y, w, h, fill):
    g = ET.SubElement(parent, f"{{{SVG_NS}}}g", id=ident)
    ET.SubElement(g, f"{{{SVG_NS}}}rect", x=str(x), y=str(y), width=str(w), height=str(h), fill=fill)


def add_frame(root, element, state, border, fill, x0, y0, width=1, inner=None, interior=True):
    """A frame `width` px wide: its outer pixel `border`, the rest `inner`
    (the fill by default); `state` None names it `element-<part>`
    (Kvantum's default button)."""
    name = element if state is None else f"{element}-{state}"
    inner = inner or fill

    def pixel(ax, ay, w, h):
        return border if ax in (0, w - 1) or ay in (0, h - 1) else inner
    add_pixel_frame(root, name, (width,) * 4, pixel, fill if interior else None, x0, y0, interior=interior)


def paint(g, x, y, w, h, spec):
    """A rect painted `spec`: a colour, (colour, opacity) or None (nothing)."""
    if spec is None:
        return
    colour, opacity = spec if isinstance(spec, tuple) else (spec, 1)
    attrs = dict(x=str(x), y=str(y), width=str(w), height=str(h), fill=colour)
    if opacity != 1:
        attrs["opacity"] = f"{opacity:g}"
    ET.SubElement(g, f"{{{SVG_NS}}}rect", **attrs)


def add_pixel_frame(root, name, widths, pixel, fill, x0, y0, parts=PARTS, interior=True):
    """A frame whose widths are (top, bottom, left, right): pixel(ax, ay, w, h)
    gives the paint of each pixel of the frame's grid (`w` x `h`, the
    interior CELL px), `fill` the interior's (drawn unless not `interior`)."""
    t, b, l, r = widths
    c = CELL
    w, h = l + c + r, t + c + b
    if interior:
        g = ET.SubElement(root, f"{{{SVG_NS}}}g", id=name)
        ET.SubElement(g, f"{{{SVG_NS}}}rect", x=str(x0 + l), y=str(y0 + t), width=str(c), height=str(c),
                      fill="#000", opacity="0")
        paint(g, x0 + l, y0 + t, c, c, fill)
    boxes = {"topleft": (0, 0, l, t), "top": (l, 0, c, t), "topright": (l + c, 0, r, t),
             "left": (0, t, l, c), "right": (l + c, t, r, c),
             "bottomleft": (0, t + c, l, b), "bottom": (l, t + c, c, b), "bottomright": (l + c, t + c, r, b)}
    for part in parts:
        bx, by, bw, bh = boxes[part]
        if not bw or not bh:
            continue
        g = ET.SubElement(root, f"{{{SVG_NS}}}g", id=f"{name}-{part}")
        # An invisible box fixes the element's size (Kvantum stretches it).
        ET.SubElement(g, f"{{{SVG_NS}}}rect", x=str(x0 + bx), y=str(y0 + by), width=str(bw), height=str(bh),
                      fill="#000", opacity="0")
        # Kvantum stretches the edges: an edge is drawn as runs along its
        # length (rows for top and bottom, columns for the sides), never as
        # pixels, whose seams would land between screen pixels.
        if part in ("left", "right"):
            for px in range(bx, bx + bw):
                runs(g, [(py, pixel(px, py, w, h)) for py in range(by, by + bh)],
                     lambda a, n, spec, px=px: paint(g, x0 + px, y0 + a, 1, n, spec))
        else:
            for py in range(by, by + bh):
                runs(g, [(px, pixel(px, py, w, h)) for px in range(bx, bx + bw)],
                     lambda a, n, spec, py=py: paint(g, x0 + a, y0 + py, n, 1, spec))


def runs(g, cells, draw):
    """Call draw(start, length, spec) for each run of equal paint in cells."""
    start, spec, n = None, None, 0
    for pos, cell in cells + [(None, object())]:
        if n and cell == spec and pos == start + n:
            n += 1
            continue
        if n:
            draw(start, n, spec)
        start, spec, n = pos, cell, 1


# Tabs (Folder Options, measured): the selected tab is the page's colour,
# open at the bottom and 2 px taller; the others are the window's colour
# (none: the window shows) with the same border, #D8EAF9 when hovered.
# Kvantum gives every tab the same frame widths, so tabs have a 3 px top
# whose upper 2 px only the selected tab paints.
TAB_TOP = 3
LIGHT_TABS = {"border": "#D9D9D9", "page": ("#FFFFFF", 0.9), "hover": "#D8EAF9"}
DARK_TABS = {"border": "#3F3F3F", "page": ("#2C2C2C", 0.9), "hover": hexc(over(ACCENT, 0.25, (0x20, 0x20, 0x20)))}
TABS = {"Windows-modern": LIGHT_TABS, "Windows-modernDark": DARK_TABS}


def add_tabs(root, colours, x0, y0):
    border, page = colours["border"], colours["page"]
    widths = (TAB_TOP, 1, 1, 1)

    def tab(fill, selected):
        def pixel(ax, ay, w, h):
            top = 0 if selected else TAB_TOP - 1
            if ay < top:
                return None
            if ay == h - 1:
                # Kvantum puts the selected tab over the page's top line and
                # the others just above it.
                return page if selected else fill
            if ay == top or ax == 0 or ax == w - 1:
                return border
            return fill
        return pixel

    x = x0
    for state, fill, selected in (("normal", None, False), ("focused", colours["hover"], False),
                                  ("toggled", page, True)):
        add_pixel_frame(root, f"tab-{state}", widths, tab(fill, selected), fill, x, y0)
        x += CELL + 6
    # The page: a 1 px border round the page's colour.
    def frame(ax, ay, w, h):
        return border if ax in (0, w - 1) or ay in (0, h - 1) else page
    add_pixel_frame(root, "tabframe-normal", (1, 1, 1, 1), frame, page, x, y0)
    x += CELL + 6
    # Where the selected tab meets the page: Kvantum leaves the page's top
    # line out under it and draws these at its ends.
    for side in ("top", "bottom", "left", "right"):
        for end in ("leftjunct", "rightjunct"):
            g = ET.SubElement(root, f"{{{SVG_NS}}}g", id=f"tabframe-normal-{side}-{end}")
            paint(g, x, y0, 1, 1, border)
            x += 3


# Scroll bars (Folder Options' list, measured): 17 px, an #F0F0F0 track,
# a #CDCDCD thumb 1 px in from its sides (#A6A6A6 hovered or held; #606060
# while dragged, Windows' value), 17 px arrow buttons with a #606060
# chevron (hovered: #DADADA, black chevron). An arrow that cannot scroll
# further stays as it is (Kvantum calls it "disabled"). Dark: Explorer's
# dark scroll bars could not be measured (no window scrolled); derived.
SCROLL = 17
LIGHT_SCROLL = {"track": "#F0F0F0", "thumb": {"normal": "#CDCDCD", "focused": "#A6A6A6", "pressed": "#606060"},
                "button": {"normal": ("#F0F0F0", "#606060"), "focused": ("#DADADA", "#000000"),
                           "pressed": ("#606060", "#FFFFFF"), "disabled": ("#F0F0F0", "#606060")}}
DARK_SCROLL = {"track": "#171717", "thumb": {"normal": "#4D4D4D", "focused": "#7A7A7A", "pressed": "#A6A6A6"},
               "button": {"normal": ("#171717", "#A6A6A6"), "focused": ("#373737", "#FFFFFF"),
                          "pressed": ("#A6A6A6", "#000000"), "disabled": ("#171717", "#A6A6A6")}}
SCROLLS = {"Windows-modern": LIGHT_SCROLL, "Windows-modernDark": DARK_SCROLL}
# The up arrow's chevron, 7 x 6, 6 px down and 5 px in from the button's corner.
CHEVRON = """
...X...
..XXX..
.XXXXX.
XXX.XXX
XX...XX
X.....X
"""


def add_scrollbar(root, colours, x0, y0):
    n = SCROLL
    x = x0
    g = ET.SubElement(root, f"{{{SVG_NS}}}g", id="scrollbargroove-normal")
    paint(g, x, y0, n, n, colours["track"])
    x += n + 4
    for state, fill in colours["thumb"].items():
        def pixel(ax, ay, w, h):
            return None                      # the 1 px sides: the track shows
        add_pixel_frame(root, f"scrollbarslider-{state}", (0, 0, 1, 1), pixel, fill, x, y0)
        x += CELL + 6
    # Kvantum paints no scroll button background, only its arrow, centred
    # in the 17 px button, so each arrow element is the whole button,
    # background included. Horizontal bars use these turned a quarter.
    rows = [r for r in CHEVRON.strip("\n").split("\n")]
    for state, (fill, glyph) in colours["button"].items():
        for direction in ("up", "down"):
            w = h = n
            g = ET.SubElement(root, f"{{{SVG_NS}}}g", id=f"scrollarrow-{direction}-{state}")
            ET.SubElement(g, f"{{{SVG_NS}}}rect", x=str(x), y=str(y0), width=str(w), height=str(h), fill="#000", opacity="0")
            paint(g, x, y0, w, h, fill)
            for ry, row in enumerate(rows):
                for rx, ch in enumerate(row):
                    if ch != "X":
                        continue
                    px, py = 5 + rx, 6 + ry           # up
                    if direction == "down":
                        py = n - 1 - py
                    paint(g, x + px, y0 + py, 1, 1, glyph)
            x += n + 4


# Progress bars: Windows 10's desktop bar (Windows' standard colours, not
# measured: nothing in the VM shows one at rest): 15 px, a 1 px #BCBCBC
# border round #E6E6E6, filled green (#06B025), not the accent. Dark is
# derived.
PROGRESS = 15
LIGHT_PROGRESS = {"border": "#BCBCBC", "track": "#E6E6E6", "fill": "#06B025", "disabled": "#BCBCBC"}
DARK_PROGRESS = {"border": "#3F3F3F", "track": "#2B2B2B", "fill": "#06B025", "disabled": "#5A5A5A"}
PROGRESSES = {"Windows-modern": LIGHT_PROGRESS, "Windows-modernDark": DARK_PROGRESS}


def add_progress(root, colours, x0, y0):
    def framed(ax, ay, w, h):
        return colours["border"]
    add_pixel_frame(root, "progress-normal", (1, 1, 1, 1), framed, colours["track"], x0, y0)
    x = x0 + CELL + 6
    # Kvantum draws the fill over the bar's border, so the fill carries the
    # border on three sides; its leading edge is left clear (the track).
    def fill_edge(ax, ay, w, h):
        return None if ax == w - 1 and 0 < ay < h - 1 else colours["border"]
    for name, fill in (("progress-pattern-normal", colours["fill"]),
                       ("progress-pattern-disabled-normal", colours["disabled"])):
        add_pixel_frame(root, name, (1, 1, 1, 1), fill_edge, fill, x, y0)
        x += CELL + 6


# Menus (Explorer's context menus, both modes, measured): square and
# opaque, a 1 px border with 4 px inside it above and below and 2 px at
# the sides, 22 px items lit flat inside that, separators a 1 px line in
# a 7 px row, 8 px in from the items' sides (Kvantum stretches the
# separator to the row, so that is exact at SEPARATOR_W only). A checked
# item shows a bare check, a selected radio item a 6 px dot, in the text's
# colour. Kvantum draws the shadow outside the frame.
MENU_SEPARATOR = 7
LIGHT_MENU = {"border": "#A0A0A0", "fill": "#EEEEEE", "hover": "#FFFFFF", "separator": "#919191", "text": "#000000"}
DARK_MENU = {"border": "#A0A0A0", "fill": "#2B2B2B", "hover": "#414141", "separator": "#808080", "text": "#FFFFFF"}
# Disabled text: Windows' grey (GrayText), in menus of both modes. Kvantum
# takes a disabled menu item's text from the palette.
DISABLED_TEXT = "#6D6D6D"
# The submenu arrow: a thin chevron, 13 px tall, measured (dark, its
# luminance kept as opacity). Kvantum draws "menuitem-right-<state>" in a
# square [MenuItem] indicator.size wide, 2 px in from the item's text area.
MENU_ARROW_SIZE = 13
MENU_ARROW = """
53......
.83.....
..83....
...83...
....83..
.....83.
......X2
.....83.
....83..
...83...
..83....
.83.....
53......
"""
# Windows 10's menu check (ClearType, its luminance kept as opacity) and
# radio dot, measured on the desktop's View menu (dark).
MENU_CHECK = """
...........4
..........47
.........470
........470.
1......470..
45....470...
.45..470....
..46570.....
...470......
"""
MENU_DOT = """
.6XX6.
6XXXX6
XXXXXX
XXXXXX
6XXXX6
.6XX6.
"""
MENUS = {"Windows-modern": LIGHT_MENU, "Windows-modernDark": DARK_MENU}
SEPARATOR_W = 290   # Kvantum stretches the separator to the row: 8 px in at this width (a Dolphin menu)


MENU_FRAME_V, MENU_FRAME_H = 5, 3    # the border and 4 px inside it / 2 px at the sides
MENU_SHADOW = (0.44, 0.33, 0.17, 0.055, 0.01)   # Windows 10's, right and below, measured


def shadowed(edge, d):
    """A popup's frame pixel with Windows' shadow (MENU_SHADOW) d px deep
    to the right and below, outside the frame drawn by edge."""
    def pixel(ax, ay, w, h):
        right, bottom = w - d - 1, h - d - 1          # the popup's last pixels
        if d <= ax <= right and d <= ay <= bottom:
            return edge(ax - d, ay - d, w - 2 * d, h - 2 * d)
        dx, dy = ax - right, ay - bottom
        if dx > 0 and dy > 0:
            return ("#000000", round(MENU_SHADOW[dx - 1] * MENU_SHADOW[dy - 1] / MENU_SHADOW[0], 3))
        if dx > 0 and ay >= d + 2:
            return ("#000000", MENU_SHADOW[dx - 1])
        if dy > 0 and ax >= d + 2:
            return ("#000000", MENU_SHADOW[dy - 1])
        return None
    return pixel


def add_shadow_hints(root, name, d, x, y):
    """Kvantum takes a popup's shadow depth from these, against the frame."""
    for side in ("left", "top", "right", "bottom"):
        ET.SubElement(root, f"{{{SVG_NS}}}rect", id=f"{name}-shadow-hint-{side}", x=str(x), y=str(y),
                      width=str(d if side in ("left", "right") else 1), height=str(d if side in ("top", "bottom") else 1),
                      fill="#000", opacity="0")
        x += d + 2
    return x


def add_menu(root, colours, x0, y0):
    def edge(ax, ay, w, h):
        return colours["border"] if ax in (0, w - 1) or ay in (0, h - 1) else colours["fill"]
    fv, fh = MENU_FRAME_V, MENU_FRAME_H
    add_pixel_frame(root, "menu-normal", (fv, fv, fh, fh), edge, colours["fill"], x0, y0)
    x = x0 + CELL + 10
    # Composited, Kvantum draws "menu-shadow-*" in place of the frame, over
    # the frame and the shadow depth (menu_shadow_depth) outside it: the
    # shadow, then the same border and padding. Its hints give the depth.
    d = len(MENU_SHADOW)
    tv, th = d + fv, d + fh
    add_pixel_frame(root, "menu-shadow", (tv, tv, th, th), shadowed(edge, d), colours["fill"], x, y0)
    hx = add_shadow_hints(root, "menu", d, x + 2 * th + CELL + 4, y0)
    x = hx + 6
    # A hovered item is "toggled" (selected) to Kvantum; a missing state
    # falls back to "normal", so that is drawn empty.
    for state, fill in (("normal", None), ("focused", colours["hover"]), ("pressed", colours["hover"]),
                        ("toggled", colours["hover"])):
        add_pixel_frame(root, f"menuitem-{state}", (2, 2, 5, 5), lambda *a, f=fill: f, fill, x, y0)
        x += CELL + 14
    g = ET.SubElement(root, f"{{{SVG_NS}}}g", id="menuitem-separator")
    ET.SubElement(g, f"{{{SVG_NS}}}rect", x=str(x), y=str(y0), width=str(SEPARATOR_W), height=str(MENU_SEPARATOR),
                  fill="#000", opacity="0")
    paint(g, x + 8, y0 + 3, SEPARATOR_W - 16, 1, colours["separator"])
    x += SEPARATOR_W + 4
    # Checks and radio dots: "menu-<checkbox|radio>-<state>" in a
    # CHECK_SIZE box (Kvantum draws them at check_size). Unchecked ones exist but are empty:
    # without them Kvantum would draw a dialog's check box in the menu.
    for kind, mark, offset in (("checkbox", MENU_CHECK, (0, 2)), ("radio", MENU_DOT, (3, 3))):
        for state in ("normal", "focused", "checked-normal", "checked-focused") + (
                ("tristate-normal", "tristate-focused") if kind == "checkbox" else ()):
            g = ET.SubElement(root, f"{{{SVG_NS}}}g", id=f"menu-{kind}-{state}")
            ET.SubElement(g, f"{{{SVG_NS}}}rect", x=str(x), y=str(y0), width=str(CHECK_SIZE), height=str(CHECK_SIZE), fill="#000", opacity="0")
            if state.startswith("checked"):
                pixels(g, mark, x + offset[0], y0 + offset[1], colours["text"])
            elif state.startswith("tristate"):
                paint(g, x + 3, y0 + 5, 7, 2, colours["text"])
            x += 20
    # Submenu arrows, right-aligned in their square; mirrored for
    # right-to-left menus.
    n = MENU_ARROW_SIZE
    rows = MENU_ARROW.strip("\n").split("\n")
    mirrored = "\n".join(r[::-1] for r in rows)
    for direction, art, dx in (("right", MENU_ARROW, n - len(rows[0])), ("left", mirrored, 0)):
        for state, colour in (("normal", colours["text"]), ("focused", colours["text"]), ("disabled", DISABLED_TEXT)):
            g = ET.SubElement(root, f"{{{SVG_NS}}}g", id=f"menuitem-{direction}-{state}")
            ET.SubElement(g, f"{{{SVG_NS}}}rect", x=str(x), y=str(y0), width=str(n), height=str(n), fill="#000", opacity="0")
            pixels(g, art, x + dx, y0, colour)
            x += n + 4


# Item views (Explorer, measured): hover is a flat tint without a border;
# a selection has a 1 px border, the same when hovered; a selection in a
# view or window without focus is grey. Kvantum: "focused" is hovered,
# "pressed" selected in a focused view, "toggled" selected otherwise, and
# "-inactive" in an inactive window. (border, fill) per state; None draws
# no border. Dolphin paints its rubber band beneath its items, so the
# fills are translucent: each is the least opaque colour that gives
# Windows' value over the view's background (VIEW_BASE).
LIGHT_ITEMS = {"focused": (None, "#E5F3FF"), "pressed": ("#99D1FF", "#CCE8FF"), "toggled": (None, "#D9D9D9"),
               "pressed-inactive": (None, "#D9D9D9"), "toggled-inactive": (None, "#D9D9D9")}
DARK_ITEMS = {"focused": (None, "#4D4D4D"), "pressed": ("#3C3C3C", "#777777"), "toggled": ("#232323", "#333333"),
              "pressed-inactive": ("#232323", "#333333"), "toggled-inactive": ("#232323", "#333333")}
ITEMS = {"Windows-modern": LIGHT_ITEMS, "Windows-modernDark": DARK_ITEMS}
VIEW_BASE = {"Windows-modern": "#FFFFFF", "Windows-modernDark": "#2C2C2C"}   # [GeneralColors] base.color
# The palette: Kvantum draws the rubber band in the selection colour
# (a border, filled at 20 %), so that stays Windows' blue; Dolphin writes
# selected names in the selected-text colour, on the pale blue above, so
# that is black in the light variant (text selected in fields too).
SELECTION = {"Windows-modern": {"highlight.color": hexc(ACCENT), "inactive.highlight.color": "#D9D9D9",
                                "highlight.text.color": "#000000"},
             "Windows-modernDark": {}}
SELECTED_TEXT = {"Windows-modern": "#000000", "Windows-modernDark": "#FFFFFF"}
ITEM_FRAME = 2      # [ItemView]'s frame: the border, then a pixel of fill


def translucent(target, base):
    """(colour, opacity) that gives target over base, as transparent as possible."""
    t, b = rgb(target), rgb(base)
    a = max((bc - tc) / bc if tc < bc else (tc - bc) / (255 - bc) if tc > bc else 0 for tc, bc in zip(t, b))
    if a == 0:
        return None
    colour = tuple(max(0, min(255, round((tc - bc * (1 - a)) / a))) for tc, bc in zip(t, b))
    return (hexc(colour), round(a, 3))


def add_itemview(root, colours, base, x0, y0):
    x = x0
    for state, (border, fill) in colours.items():
        border = translucent(border, base) if border else None
        fill = translucent(fill, base)

        def pixel(ax, ay, w, h, border=border, fill=fill):
            return border if border and (ax in (0, w - 1) or ay in (0, h - 1)) else fill
        f = ITEM_FRAME
        add_pixel_frame(root, f"itemview-{state}", (f, f, f, f), pixel, fill, x, y0)
        x += 2 * f + CELL + 6


# Tooltips (Explorer's, measured in both modes): opaque and square, a
# 1 px #767676 border, #575757 text (light) or white on #2B2B2B (dark),
# and the menus' shadow. Kvantum frames a tooltip PM_ToolTipLabelFrameWidth
# deep on every side (TOOLTIP_FRAME, plus the shadow when composited) and
# insets its text by that and a pixel: 4 px inside the border here
# (Windows: 5 at the sides, about 2 above).
LIGHT_TOOLTIP = {"border": "#767676", "fill": "#FFFFFF", "text": "#575757"}
DARK_TOOLTIP = {"border": "#767676", "fill": "#2B2B2B", "text": "#FFFFFF"}
TOOLTIPS = {"Windows-modern": LIGHT_TOOLTIP, "Windows-modernDark": DARK_TOOLTIP}
TOOLTIP_FRAME = 4   # the border and 3 px inside it


def add_tooltip(root, colours, x0, y0):
    def edge(ax, ay, w, h):
        return colours["border"] if ax in (0, w - 1) or ay in (0, h - 1) else colours["fill"]
    f, d = TOOLTIP_FRAME, len(MENU_SHADOW)
    add_pixel_frame(root, "tooltip-normal", (f, f, f, f), edge, colours["fill"], x0, y0)
    x = x0 + 2 * f + CELL + 6
    t = f + d
    add_pixel_frame(root, "tooltip-shadow", (t, t, t, t), shadowed(edge, d), colours["fill"], x, y0, interior=False)
    add_shadow_hints(root, "tooltip", d, x + 2 * t + CELL + 4, y0)


# Tool button menu arrows ("tarrow-<direction>-<state>", the toolbar's
# indicator): the chevron of Explorer's recent-locations button, 7 x 5,
# measured (light; its luminance kept as opacity) in an 8 px square:
# #808080 at rest, #515151 hovered (light); white at rest (dark).
TOOL_ARROW = """
.4...4.
4X5.5X4
.5X8X5.
..5X5..
...2...
"""
TOOL_ARROW_SIZE = 8
LIGHT_TOOL_ARROW = {"normal": "#808080", "focused": "#515151", "pressed": "#515151", "toggled": "#515151",
                    "disabled": "#BFBFBF"}
DARK_TOOL_ARROW = {"normal": "#FFFFFF", "focused": "#FFFFFF", "pressed": "#FFFFFF", "toggled": "#FFFFFF",
                   "disabled": "#6D6D6D"}
TOOL_ARROWS = {"Windows-modern": LIGHT_TOOL_ARROW, "Windows-modernDark": DARK_TOOL_ARROW}


def turned(art):
    """The art turned a quarter clockwise."""
    rows = art.strip("\n").split("\n")
    return "\n".join("".join(rows[len(rows) - 1 - r][c] for r in range(len(rows))) for c in range(len(rows[0])))


# Toolbar buttons and menu bar items (Device Manager's toolbar, Notepad's
# menu bar, measured light): flat at rest; hovered #E5F3FF with a 1 px
# #CCE8FF border; pressed, open or checked #CCE8FF with #99D1FF. Square.
# A toolbar button is 23 x 21 round a 16 px icon. Windows 10 has no dark
# Win32 toolbars: the dark variant takes Explorer's dark list colours.
# (border, fill) per state; None draws nothing.
LIGHT_FLAT = {"normal": (None, None), "focused": ("#CCE8FF", "#E5F3FF"), "pressed": ("#99D1FF", "#CCE8FF"),
              "toggled": ("#99D1FF", "#CCE8FF"), "disabled": (None, None)}
DARK_FLAT = {"normal": (None, None), "focused": ("#4D4D4D", "#4D4D4D"), "pressed": ("#3C3C3C", "#777777"),
             "toggled": ("#3C3C3C", "#777777"), "disabled": (None, None)}
FLATS = {"Windows-modern": LIGHT_FLAT, "Windows-modernDark": DARK_FLAT}
FLAT_ELEMENTS = ("tbutton", "flatbutton", "menubaritem")   # [ToolbarButton], [PanelButtonTool], [MenuBarItem]
# Notepad's menu bar: the text 8 px in from the item's edges (the border
# and 7 px).
MENUBAR_TEXT_MARGIN = 7
MENUBAR_TEXT_MARGIN_V = 0

# Combo boxes' (and menu buttons') drop-down arrow: the Run dialog's 10 x 6
# chevron, measured (its coverage over white kept as opacity), black in
# the light variant, white in the dark one, in a 10 px square.
COMBO_ARROW = """
.2......2.
063....360
.063..360.
..063360..
...0660...
....00....
"""
COMBO_ARROW_SIZE = 10
LIGHT_COMBO_ARROW = {"normal": "#000000", "focused": "#000000", "pressed": "#000000", "toggled": "#000000",
                     "disabled": "#BFBFBF"}
DARK_COMBO_ARROW = {"normal": "#FFFFFF", "focused": "#FFFFFF", "pressed": "#FFFFFF", "toggled": "#FFFFFF",
                    "disabled": "#6D6D6D"}
COMBO_ARROWS = {"Windows-modern": LIGHT_COMBO_ARROW, "Windows-modernDark": DARK_COMBO_ARROW}

# Group boxes (the Mouse control panel, measured): a square 1 px #DCDCDC
# frame, its top line through the title. Dark derived (the tabs' border).
GROUP_BORDER = {"Windows-modern": "#DCDCDC", "Windows-modernDark": "#3F3F3F"}


def add_flat(root, colours, x0, y0):
    x = x0
    for element in FLAT_ELEMENTS:
        for state, (border, fill) in colours.items():
            add_frame(root, element, state, border, fill, x, y0)
            x += 2 + CELL + 4
    return x


def add_arrows(root, prefix, art, size, colours, x0, y0):
    """`art` (pointing down) and its three turns, centred in a `size` px
    square, as <prefix>-<direction>-<state>."""
    down = art.strip("\n")
    left = turned(down)
    up = turned(left)
    right = turned(up)
    x = x0
    for direction, glyph in (("down", down), ("left", left), ("up", up), ("right", right)):
        rows = glyph.split("\n")
        dx, dy = (size - len(rows[0])) // 2, (size - len(rows)) // 2
        for state, colour in colours.items():
            g = ET.SubElement(root, f"{{{SVG_NS}}}g", id=f"{prefix}-{direction}-{state}")
            ET.SubElement(g, f"{{{SVG_NS}}}rect", x=str(x), y=str(y0), width=str(size), height=str(size),
                          fill="#000", opacity="0")
            pixels(g, glyph, x + dx, y0 + dy, colour)
            x += size + 4


def add_tool_arrows(root, colours, x0, y0):
    add_arrows(root, "tarrow", TOOL_ARROW, TOOL_ARROW_SIZE, colours, x0, y0)


# Column headers (Explorer's Details view, measured in both modes): no
# fill and a 1 px separator at each column's right end; a hovered or
# pressed column is filled flat, its separator included. 25 px tall.
# Labels #4C607A (light) or #DEDEDE (dark). Kvantum draws a column's
# separator from its frame's right part when the theme has no
# "header-separator", so each state can cover its own. The fills are
# opaque (Kvantum paints that edge twice: a translucent one doubles).
LIGHT_HEADER = {"separator": "#E5E5E5", "focused": "#D9EBF9", "pressed": "#BCDCF4",
                "text": "#4C607A", "arrow": "#595959"}
DARK_HEADER = {"separator": "#636363", "focused": "#434343", "pressed": "#838383",
               "text": "#DEDEDE", "arrow": "#ACACAC"}
HEADERS = {"Windows-modern": LIGHT_HEADER, "Windows-modernDark": DARK_HEADER}
HEADER_TEXT_MARGIN = (3, 4, 7, 7)     # top, bottom, left, right: 25 px with Segoe UI 10 pt
# Explorer's sort chevron, 9 x 5 (measured; its coverage, light), for an
# ascending column. Qt calls ascending "SortDown" (QHeaderView, Dolphin),
# which Kvantum draws with "<element>-down-": that one gets this glyph.
SORT_ARROW = """
...070...
..0X690..
.0X4.290.
0X4...290
03.....22
"""
SORT_ARROW_SIZE = 9


def add_header(root, colours, x0, y0):
    x = x0
    for state in STATES:
        fill = colours[state] if state in ("focused", "pressed") else None
        edge = fill or colours["separator"]

        def pixel(ax, ay, w, h, edge=edge, fill=fill):
            return edge if ax == w - 1 else fill
        add_pixel_frame(root, f"header-{state}", (0, 0, 0, 1), pixel, fill, x, y0)
        x += CELL + 5
    n = SORT_ARROW_SIZE
    art = SORT_ARROW.strip("\n")
    flipped = "\n".join(reversed(art.split("\n")))
    rows = art.split("\n")
    dx, dy = (n - len(rows[0])) // 2, (n - len(rows)) // 2
    for direction, glyph in (("down", art), ("up", flipped)):
        for state in STATES:
            g = ET.SubElement(root, f"{{{SVG_NS}}}g", id=f"harrow-{direction}-{state}")
            ET.SubElement(g, f"{{{SVG_NS}}}rect", x=str(x), y=str(y0), width=str(n), height=str(n), fill="#000", opacity="0")
            pixels(g, glyph, x + dx, y0 + dy, colours["arrow"] if state != "disabled" else DISABLED_TEXT)
            x += n + 4


# Spin boxes: Windows 10's up-down buttons are two framed 15 x 9 buttons
# stacked at the field's end (measured), but Kvantum draws stacked
# buttons as a square arrow each, over the field: only their triangles
# are Windows'. A 5 x 3 triangle, black (light) or white (dark), grey
# when disabled (#6D6D6D, measured), centred in a 9 px square.
SPIN_ARROW = """
..X..
.XXX.
XXXXX
"""
SPIN_ARROW_SIZE = 9
SPIN_BUTTON_WIDTH = 17     # Windows' 18 px column, sharing the field's border
LIGHT_SPIN = {"normal": "#000000", "focused": "#000000", "pressed": "#000000", "toggled": "#000000",
              "disabled": DISABLED_TEXT}
DARK_SPIN = {"normal": "#FFFFFF", "focused": "#FFFFFF", "pressed": "#FFFFFF", "toggled": "#FFFFFF",
             "disabled": DISABLED_TEXT}
SPINS = {"Windows-modern": LIGHT_SPIN, "Windows-modernDark": DARK_SPIN}


def add_spin_arrows(root, colours, x0, y0):
    n = SPIN_ARROW_SIZE
    up = SPIN_ARROW.strip("\n")
    down = "\n".join(reversed(up.split("\n")))
    rows = up.split("\n")
    dx, dy = (n - len(rows[0])) // 2, (n - len(rows)) // 2
    x = x0
    for prefix in ("", "flat-"):
        for direction, art in (("up", up), ("down", down)):
            for state, colour in colours.items():
                g = ET.SubElement(root, f"{{{SVG_NS}}}g", id=f"{prefix}spin-{direction}-{state}")
                ET.SubElement(g, f"{{{SVG_NS}}}rect", x=str(x), y=str(y0), width=str(n), height=str(n), fill="#000", opacity="0")
                pixels(g, art, x + dx, y0 + dy, colour)
                x += n + 4


# Sliders (Windows 10's trackbar, measured in Mouse settings; Windows has
# no dark one, so the dark variant applies the same rules to dark
# colours): a 4 px track, a 1 px border around its fill, the same on both
# sides of the thumb; an 11 x 18 thumb in the accent, near-black hovered,
# light grey pressed; ticks 1 px wide, 3 long. Windows points a thumb at
# its ticks; Kvantum makes a tickless thumb square, so every thumb is
# Windows' rectangle (no "-tickless" element).
LIGHT_SLIDER = {"border": "#D6D6D6", "fill": "#E7EAEA", "tick": "#C4C4C4",
                "thumb": {"normal": hexc(ACCENT), "focused": "#171717", "pressed": "#CCCCCC",
                          "toggled": hexc(ACCENT), "disabled": "#CCCCCC"}}
DARK_SLIDER = {"border": "#6B6B6B", "fill": "#404040", "tick": "#6B6B6B",
               "thumb": {"normal": hexc(ACCENT), "focused": "#F2F2F2", "pressed": "#6D6D6D",
                         "toggled": hexc(ACCENT), "disabled": "#6D6D6D"}}
SLIDERS = {"Windows-modern": LIGHT_SLIDER, "Windows-modernDark": DARK_SLIDER}
SLIDER_TRACK = 4
# Along the track, across it: Windows' is 19 px across, but Kvantum
# makes that even (SC_SliderGroove), and 18 sits evenly on the track.
SLIDER_THUMB = (11, 18)


def add_slider(root, colours, x0, y0):
    x = x0
    for state in STATES:
        add_frame(root, "slider", state, colours["border"], colours["fill"], x, y0)
        x += CELL + 6
    w, h = SLIDER_THUMB
    for state, colour in colours["thumb"].items():
        rect(root, f"slidercursor-{state}", x, y0, w, h, colour)
        x += w + 4
    g = ET.SubElement(root, f"{{{SVG_NS}}}g", id="slider-tick-normal")
    ET.SubElement(g, f"{{{SVG_NS}}}rect", x=str(x), y=str(y0), width="5", height="1", fill="#000", opacity="0")
    ET.SubElement(g, f"{{{SVG_NS}}}rect", x=str(x + 1), y=str(y0), width="3", height="1", fill=colours["tick"])


def set_keys(text, section, keys):
    """Set `keys` in [section] of a .kvconfig, keeping everything else."""
    lines = text.split("\n")
    try:
        start = lines.index(f"[{section}]")
    except ValueError:
        raise SystemExit(f"no [{section}] section")
    end = next((i for i in range(start + 1, len(lines)) if lines[i].startswith("[")), len(lines))
    for key, value in keys.items():
        for i in range(start + 1, end):
            if lines[i].split("=", 1)[0].strip() == key:
                lines[i] = f"{key}={value}"
                # A key given twice: Kvantum would read the last one.
                dupes = [j for j in range(i + 1, end) if lines[j].split("=", 1)[0].strip() == key]
                for j in reversed(dupes):
                    del lines[j]
                end -= len(dupes)
                break
        else:
            at = end
            while at > start + 1 and not lines[at - 1].strip():
                at -= 1
            lines.insert(at, f"{key}={value}")
            end += 1
    return "\n".join(lines)


# Kvantum stretches each frame element to these widths.
KVCONFIG = {section: {f"frame.{side}": WIDTH[element] for side in ("top", "bottom", "left", "right")}
            for section, element in (("PanelButtonCommand", "button"), ("ComboBox", "combo"),
                                     ("LineEdit", "lineedit"))}


def main():
    kdir = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path(__file__).resolve().parents[2] / "Kvantum/Windows-modern"
    for theme, controls in VARIANTS.items():
        svg = kdir / f"{theme}.svg"
        tree = ET.parse(svg)
        root = tree.getroot()
        y = 0
        remove(root, re.compile(r"^button-default(-(%s))?$" % "|".join(PARTS)))
        for element, states in controls.items():
            remove(root, element_ids(element))
            w = WIDTH[element]
            x = ORIGIN_X
            for state, (border, fill) in states.items():
                add_frame(root, element, state, border, fill, x, y, w)
                x += 2 * w + CELL + 4
            if element == "button":
                accent = hexc(ACCENT)
                add_frame(root, "button-default", None, accent, None, x, y, w, inner=accent, interior=False)
            y += 2 * w + CELL + 4
        remove(root, re.compile(r"^(checkbox|radio)(-checked|-tristate)?-(%s)$" % "|".join(STATES)))
        for name, kind, mark in INDICATORS:
            x = ORIGIN_X
            for state, (colour, fill) in CHECKS[theme].items():
                add_indicator(root, f"{name}-{state}", kind, mark, colour, fill, x, y)
                x += CHECK_SIZE + 4
            y += CHECK_SIZE + 4
        remove(root, re.compile(r"^tab-(%s)(-(%s))?$" % ("|".join(STATES), "|".join(PARTS))))
        remove(root, re.compile(r"^tabframe-normal(-(%s)|-(top|bottom|left|right)-(left|right)junct)?$" % "|".join(PARTS)))
        add_tabs(root, TABS[theme], ORIGIN_X, y)
        y += 20
        remove(root, re.compile(r"^(scrollbargroove|scrollbarslider|scrollarrow-(up|down|left|right))-(%s)(-(%s))?$"
                                % ("|".join(STATES), "|".join(PARTS))))
        add_scrollbar(root, SCROLLS[theme], ORIGIN_X, y)
        y += SCROLL + 4
        remove(root, re.compile(r"^progress(-pattern)?(-disabled)?-normal(-(%s))?$" % "|".join(PARTS)))
        add_progress(root, PROGRESSES[theme], ORIGIN_X, y)
        y += CELL + 6
        remove(root, re.compile(r"^(menu-normal|menu-shadow|menuitem-(%s))(-(%s))?$|^menuitem-separator$|^menu-shadow-hint-(left|top|right|bottom)$"
                                % ("|".join(STATES), "|".join(PARTS))))
        remove(root, re.compile(r"^menu-(checkbox|radio)(-checked|-tristate)?-(normal|focused)$"))
        remove(root, re.compile(r"^menuitem-(left|right)-(normal|focused|disabled)$"))
        add_menu(root, MENUS[theme], ORIGIN_X, y)
        y += 2 * (len(MENU_SHADOW) + MENU_FRAME_V) + CELL + 10
        remove(root, re.compile(r"^itemview-(%s)(-(%s))?$" % ("|".join(ITEMS[theme]), "|".join(PARTS))))
        add_itemview(root, ITEMS[theme], VIEW_BASE[theme], ORIGIN_X, y)
        y += 2 * ITEM_FRAME + CELL + 10
        remove(root, re.compile(r"^tooltip-(normal|shadow)(-(%s))?$|^tooltip-shadow-hint-(left|top|right|bottom)$"
                                % "|".join(PARTS)))
        add_tooltip(root, TOOLTIPS[theme], ORIGIN_X, y)
        y += 2 * (TOOLTIP_FRAME + len(MENU_SHADOW)) + CELL + 10
        remove(root, re.compile(r"^tarrow-(up|down|left|right)-(%s)$" % "|".join(STATES)))
        add_tool_arrows(root, TOOL_ARROWS[theme], ORIGIN_X, y)
        y += TOOL_ARROW_SIZE + 10
        remove(root, re.compile(r"^(%s)-(%s)(-(%s))?$" % ("|".join(FLAT_ELEMENTS), "|".join(STATES), "|".join(PARTS))))
        add_flat(root, FLATS[theme], ORIGIN_X, y)
        y += CELL + 10
        remove(root, re.compile(r"^arrow-(up|down|left|right)-(%s)$" % "|".join(STATES)))
        add_arrows(root, "arrow", COMBO_ARROW, COMBO_ARROW_SIZE, COMBO_ARROWS[theme], ORIGIN_X, y)
        y += COMBO_ARROW_SIZE + 10
        remove(root, re.compile(r"^group-normal(-(%s))?$" % "|".join(PARTS)))
        add_frame(root, "group", "normal", GROUP_BORDER[theme], None, ORIGIN_X, y, interior=False)
        y += CELL + 10
        remove(root, re.compile(r"^header-(%s)(-(%s))?$|^header-separator$|^harrow-(up|down)-(%s)$"
                                % ("|".join(STATES), "|".join(PARTS), "|".join(STATES))))
        add_header(root, HEADERS[theme], ORIGIN_X, y)
        y += CELL + 10
        remove(root, re.compile(r"^(flat-)?spin-(up|down)-(%s)$" % "|".join(STATES)))
        add_spin_arrows(root, SPINS[theme], ORIGIN_X, y)
        y += SPIN_ARROW_SIZE + 10
        remove(root, re.compile(r"^slider-(%s)(-(%s))?$|^slidercursor(-tickless)?-(%s)$|^slider-tick-normal$"
                                % ("|".join(STATES), "|".join(PARTS), "|".join(STATES))))
        add_slider(root, SLIDERS[theme], ORIGIN_X, y)
        y += CELL + 10
        ET.indent(tree, space=" ")
        tree.write(svg, encoding="unicode", xml_declaration=False)
        conf = kdir / f"{theme}.kvconfig"
        text = conf.read_text()
        for section, keys in KVCONFIG.items():
            text = set_keys(text, section, keys)
        text = set_keys(text, "%General", {"check_size": CHECK_SIZE})
        text = set_keys(text, "Tab", {"frame.top": TAB_TOP, "frame.bottom": 1, "frame.left": 1, "frame.right": 1})
        text = set_keys(text, "%General", {"scroll_width": SCROLL, "scroll_arrows": "true", "scroll_min_extent": SCROLL,
                                           "transient_scrollbar": "false", "transient_groove": "false"})
        text = set_keys(text, "Scrollbar", {"frame": "false", "interior": "false",
                                            "indicator.element": "scrollarrow", "indicator.size": SCROLL})
        text = set_keys(text, "ScrollbarGroove", {"interior": "true", "interior.element": "scrollbargroove", "frame": "false"})
        text = set_keys(text, "ScrollbarSlider", {"frame": "true", "interior": "true", "interior.element": "scrollbarslider",
                                                  "frame.left": 1, "frame.right": 1, "frame.top": 0, "frame.bottom": 0})
        text = set_keys(text, "%General", {"progressbar_thickness": PROGRESS})
        text = set_keys(text, "Progressbar", {"frame.top": 1, "frame.bottom": 1, "frame.left": 1, "frame.right": 1})
        text = set_keys(text, "ProgressbarContents", {"frame": "true", "frame.top": 1, "frame.bottom": 1,
                                                      "frame.left": 1, "frame.right": 1})
        # Windows 10's apps are opaque: its Transparency effects are for
        # Start, the taskbar and the Action Center only. Composited popups
        # stay (Kvantum draws the menu's shadow only then).
        text = set_keys(text, "%General", {"translucent_windows": "false", "blurring": "false",
                                           "popup_blurring": "false", "composite": "true"})
        text = set_keys(text, "Hacks", {"blur_translucent": "false", "transparent_dolphin_view": "false",
                                        "transparent_pcmanfm_sidepane": "false", "transparent_pcmanfm_view": "false"})
        text = set_keys(text, "%General", {"menu_separator_height": MENU_SEPARATOR})
        text = set_keys(text, "%General", {"menu_shadow_depth": len(MENU_SHADOW)})
        text = set_keys(text, "Menu", {"frame.top": MENU_FRAME_V, "frame.bottom": MENU_FRAME_V,
                                       "frame.left": MENU_FRAME_H, "frame.right": MENU_FRAME_H})
        # Items inside the padding, not across the whole popup.
        text = set_keys(text, "%General", {"spread_menuitems": "false"})
        text = set_keys(text, "MenuItem", {"indicator.size": MENU_ARROW_SIZE,
                                           "text.normal.color": MENUS[theme]["text"],
                                           "text.focus.color": MENUS[theme]["text"]})
        # Windows 10's lists don't alternate rows (Dolphin's Details view
        # fills every other row with this): the same as the background.
        text = set_keys(text, "GeneralColors", {"disabled.text.color": DISABLED_TEXT, **SELECTION[theme],
                                                "alt.base.color": VIEW_BASE[theme]})
        text = set_keys(text, "%General", {"tooltip_shadow_depth": len(MENU_SHADOW)})
        text = set_keys(text, "ToolTip", {"frame.top": TOOLTIP_FRAME, "frame.bottom": TOOLTIP_FRAME,
                                          "frame.left": TOOLTIP_FRAME, "frame.right": TOOLTIP_FRAME,
                                          "frame.expansion": 0})
        text = set_keys(text, "GeneralColors", {"tooltip.text.color": TOOLTIPS[theme]["text"]})
        text = set_keys(text, "ToolbarButton", {"indicator.size": TOOL_ARROW_SIZE})
        # Kvantum sizes a tool button's menu arrow from here: Fluent's 0
        # hid the arrows of Dolphin's back/forward and split buttons.
        text = set_keys(text, "PanelButtonTool", {"indicator.size": TOOL_ARROW_SIZE})
        text = set_keys(text, "ItemView", {"text.press.color": SELECTED_TEXT[theme],
                                           "text.toggle.color": SELECTED_TEXT[theme]})
        text = set_keys(text, "TabFrame", {"frame.top": 1, "frame.bottom": 1, "frame.left": 1, "frame.right": 1})
        ht, hb, hl, hr = HEADER_TEXT_MARGIN
        hc = HEADERS[theme]["text"]
        text = set_keys(text, "HeaderSection", {"frame.top": 0, "frame.bottom": 0, "frame.left": 0, "frame.right": 1,
                                                "indicator.element": "harrow", "indicator.size": SORT_ARROW_SIZE,
                                                "text.margin.top": ht, "text.margin.bottom": hb,
                                                "text.margin.left": hl, "text.margin.right": hr,
                                                "text.normal.color": hc, "text.focus.color": hc,
                                                "text.press.color": hc, "text.toggle.color": hc})
        text = set_keys(text, "%General", {"vertical_spin_indicators": "true", "spin_button_width": SPIN_BUTTON_WIDTH})
        text = set_keys(text, "IndicatorSpinBox", {"indicator.element": "spin", "indicator.size": SPIN_ARROW_SIZE})
        text = set_keys(text, "%General", {"slider_width": SLIDER_TRACK, "slider_handle_length": SLIDER_THUMB[0],
                                           "slider_handle_width": SLIDER_THUMB[1], "tickless_slider_handle_size": 0})
        text = set_keys(text, "Slider", {"frame.top": 1, "frame.bottom": 1, "frame.left": 1, "frame.right": 1})
        one = {"frame.top": 1, "frame.bottom": 1, "frame.left": 1, "frame.right": 1}
        tc = MENUS[theme]["text"]
        colours = {"text.normal.color": tc, "text.focus.color": tc, "text.press.color": tc, "text.toggle.color": tc}
        # Checked, in an inactive window: as a button at rest there (Fluent
        # wrote white on its accent fill).
        inactive = {"text.toggle.inactive.color": tc + "74"}
        text = set_keys(text, "ToolbarButton", {**one, **colours, **inactive})
        text = set_keys(text, "PanelButtonTool", {**one, **colours, **inactive})
        # The item's height is the text's and its margins: Fluent's
        # min_height added 30% of the font (24 px; Notepad's are 19).
        text = set_keys(text, "MenuBarItem", {**one, **colours, "text.margin.left": MENUBAR_TEXT_MARGIN,
                                              "text.margin.right": MENUBAR_TEXT_MARGIN,
                                              "text.margin.top": MENUBAR_TEXT_MARGIN_V,
                                              "text.margin.bottom": MENUBAR_TEXT_MARGIN_V,
                                              "min_height": 0})
        text = set_keys(text, "PanelButtonCommand", {"indicator.size": COMBO_ARROW_SIZE})
        # The title on the frame's top line, as on Windows.
        text = set_keys(text, "%General", {"groupbox_top_label": "false"})
        text = set_keys(text, "GroupBox", {**one, "frame": "true", "frame.element": "group", "interior": "false",
                                           "text.normal.color": tc, "text.focus.color": tc})
        conf.write_text(text)


if __name__ == "__main__":
    main()
