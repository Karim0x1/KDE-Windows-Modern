#!/usr/bin/env python3
"""Generate the Plasma theme files behind Windows 10's "Transparency effects".

Windows 10 has one switch for its shell's transparency (Settings >
Personalization > Colors). Plasma's is the panel's opacity (Panel Settings
> Opacity): set to Opaque (or Adaptive with a window touching the panel)
the panel and every popup of its applets use the theme's solid/ files;
otherwise, while KWin's Blur effect is on, libplasma loads the theme's
translucent/ files and KWin blurs what is behind them (with Blur off, the
plain files). Windows Modern's own surfaces follow the same rule: each
applet reads ContainmentPrefersOpaqueBackground and asks for solid/ when
it is set. Every value that depends on the switch lives here and in the
files this writes, never in an applet:

  widgets/panel-background.svg          the taskbar, Blur off: opaque
  translucent/widgets/panel-background.svg   the taskbar, Blur on
  widgets/windowsmodern-surfaces.svg    Windows Modern's own surfaces:
  solid/widgets/windowsmodern-surfaces.svg   opaque (Blur off; panel
  translucent/widgets/windowsmodern-surfaces.svg   opaque); translucent

(solid/widgets/panel-background.svg, the opaque taskbar Plasma uses for a
panel set to Opaque, is the source of the panel's shape and is not
written.)

Measured in a Windows 10 22H2 VM at 100%, transparency effects on, each
surface over a solid black and a solid white desktop: a surface that reads
B over black and W over white is its tint at opacity a = 1 - (W - B) / 255,
tint = B / a.

  taskbar           dark  #000000 at 85.5%   light #EEEEEE at 85.5%
  preview popup     dark  #323232 at 80%     light #E3E3E3 at 85.5%
                    (opaque: #282828 / #E4E4E4; hovered cards add white
                    over it, in Icon Tasks, either way)
  jump list, clock flyout, hidden icons: opaque on Windows 10 in both
                    modes; here they follow the panel like every popup.
                    Their 1 px border (jump list, clock) is #565656 at
                    50% in both modes, transparency on or off.

Translucent, a surface Windows keeps opaque takes the preview popup's
measured opacity (80% dark, 85.5% light) and the tint that gives its
opaque colour over a black desktop (dark) or a white one (light).

windowsmodern-surfaces.svg holds, each stretched over its surface:

  "preview-popup"   the window preview popup's background
  "hidden-icons"    the tray's grid of hidden icons
  "clock-flyout"    the clock and calendar flyout
  "tray-flyout"     the tray's applet flyouts (network, volume…)
  "jump-list"       the jump list's list part (recent files, actions)
  "jump-list-tasks" its tasks part (pin, close)
  "start-menu"      the Start menu
  "start-pane"      Start's rail while it is open over the app list
  "start-popup"     Start's power menu
  "flyout-*"        a frame with a 1 px border and an empty centre: the
                    border of the jump list and the clock flyout, which
                    turn off the edges against the taskbar or the screen

The whole of each written file is generated; verify-all.sh fails if one
was edited by hand. The variant (dark or light) comes from the path.

Usage: scripts/theme/transparency.py plasma/desktoptheme/Windows-modern-*
"""
import re
import sys
from pathlib import Path

TASKBAR = {"dark": ("#000000", 0.855), "light": ("#EEEEEE", 0.855)}
PREVIEW_OPAQUE = {"dark": "#282828", "light": "#E4E4E4"}
PREVIEW_TRANSLUCENT = {"dark": ("#323232", 0.8), "light": ("#E3E3E3", 0.855)}
# The other surfaces' opaque colours (measured, kept opaque by Windows 10).
OPAQUE = {
    "clock-flyout": {"dark": "#1F1F1F", "light": "#E4E4E4"},
    # The tray's applet flyouts (network, volume…): the clock flyout's
    # surface, as Windows 10's network and volume flyouts are.
    "tray-flyout": {"dark": "#1F1F1F", "light": "#E4E4E4"},
    # The tray's grid of hidden icons: the same surface, so the tray's
    # popups match (Windows 10's grid is #282828 / #E4E4E4, a lighter grey
    # than its flyouts, which looked out of place beside them).
    "hidden-icons": {"dark": "#1F1F1F", "light": "#E4E4E4"},
    "jump-list": {"dark": "#1F1F1F", "light": "#D5D5D5"},
    "jump-list-tasks": {"dark": "#101010", "light": "#E4E4E4"},
    # Start: the menu, its rail while open, and its power menu, measured
    # with transparency effects off.
    "start-menu": {"dark": "#1F1F1F", "light": "#E4E4E4"},
    "start-pane": {"dark": "#2C2C2C", "light": "#E9E9E9"},
    "start-popup": {"dark": "#2B2B2B", "light": "#E4E4E4"},
}
FLYOUT_BORDER = ("#565656", 0.5)
# The solid panel's fill, as the generator expects it in solid/.
SOLID_FILL = {"dark": "#101010", "light": "#EEEEEE"}


def panel_backgrounds(theme: Path, variant: str) -> None:
    solid = (theme / "solid/widgets/panel-background.svg").read_text()
    fill = SOLID_FILL[variant]
    pieces = solid.count(f'fill="{fill}"')
    if pieces == 0 or pieces != solid.count('style="opacity:1"'):
        sys.exit(f"{theme}: solid/widgets/panel-background.svg is not the expected "
                 f"shape ({pieces} pieces filled {fill})")
    (theme / "widgets/panel-background.svg").write_text(solid)
    tint, alpha = TASKBAR[variant]
    translucent = solid.replace(f'fill="{fill}"', f'fill="{tint}"').replace(
        'style="opacity:1"', f'style="opacity:{alpha:g}"')
    out = theme / "translucent/widgets/panel-background.svg"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(translucent)


def rect(id_, x, y, w, h, color, alpha):
    return (f'  <rect id="{id_}" x="{x}" y="{y}" width="{w}" height="{h}" '
            f'fill="{color}" fill-opacity="{alpha:g}"/>\n')


def translucent(opaque: str, variant: str):
    """The tint, at the preview popup's opacity, that looks like `opaque`
    over a black desktop (dark) or a white one (light)."""
    alpha = PREVIEW_TRANSLUCENT[variant][1]
    behind = 0 if variant == "dark" else 255
    v = int(opaque[1:3], 16)
    tint = max(0, min(255, round((v - behind * (1 - alpha)) / alpha)))
    return f"#{tint:02X}{tint:02X}{tint:02X}", alpha


def surfaces(variant: str, see_through: bool) -> str:
    preview = PREVIEW_TRANSLUCENT[variant] if see_through else (PREVIEW_OPAQUE[variant], 1)
    body = rect("preview-popup", 0, 0, 8, 8, *preview)
    for i, (name, colours) in enumerate(OPAQUE.items()):
        fill = translucent(colours[variant], variant) if see_through else (colours[variant], 1)
        body += rect(name, 24 + 8 * i, 0, 8, 8, *fill)
    # A 3 x 3 frame of 1 px pieces, its centre empty.
    color, alpha = FLYOUT_BORDER
    names = [["topleft", "top", "topright"],
             ["left", "center", "right"],
             ["bottomleft", "bottom", "bottomright"]]
    for row, line in enumerate(names):
        for col, name in enumerate(line):
            a = 0 if name == "center" else alpha
            body += rect(f"flyout-{name}", 12 + col, row, 1, 1, color, a)
    return ('<?xml version="1.0" encoding="UTF-8"?>\n'
            '<!-- Generated by scripts/theme/transparency.py: do not edit. -->\n'
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{24 + 8 * len(OPAQUE)}" height="8">\n'
            f'{body}</svg>\n')


def main(themes):
    for name in themes:
        theme = Path(name)
        match = re.search(r"(dark|light)", theme.name)
        if not match:
            sys.exit(f"{theme}: cannot tell dark from light")
        variant = match.group(1)
        panel_backgrounds(theme, variant)
        opaque = surfaces(variant, False)
        (theme / "widgets/windowsmodern-surfaces.svg").write_text(opaque)
        (theme / "solid/widgets/windowsmodern-surfaces.svg").write_text(opaque)
        (theme / "translucent/widgets/windowsmodern-surfaces.svg").write_text(
            surfaces(variant, True))
        print(f"{theme}: panel background and surfaces written ({variant})")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1:])
