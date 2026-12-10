#!/usr/bin/env python3
"""End-to-end tests of the taskbar (Icon Tasks) inside the running session.

Drives real input (uinput), finds the taskbar through AT-SPI, and reads what
a disposable test window received.

  focus  Issue #14: hovering a taskbar icon must not take keyboard focus
         from the window the user is typing in.
  shortcut  Win+1..9 activates the Nth taskbar entry (Plasma 6.8 moved these
         shortcuts into the task manager; the fork registers them itself).
  preview  Two grouped windows: clicking a window preview activates that
         window; the close button on a preview closes only its window.
  win10  The Windows 10 task button, measured on screen: 48 x 40 tiles 1 px apart,
         24 px icon, the 2 px running bar (full width when active or
         hovered, inset in the background), tiles, a group's stack seam;
         then the group's preview popup: 8 px below the thumbnails (no
         dead strip), the close button flush in the card's corner, the
         card's padding clickable. Screenshots and zoomed crops go to --out.

Before each scenario the pointer wiggles in circles: hands off the mouse.
A scenario that fails is announced and retried once.

Nothing here changes system state: the only window opened is the test
window, and it is closed again.

Usage: tests/icontasks/e2e.py [--out DIR] [SCENARIO ...]  (default: all)
"""
import argparse
import pathlib
import sys
import time

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))

from evdev import ecodes as e  # noqa: E402
from PIL import Image  # noqa: E402

from e2e import a11y  # noqa: E402
from e2e.session import Checks, screenshot  # noqa: E402
from e2e.taskbar import active_window, task_buttons  # noqa: E402
from e2e.testwindow import TestWindow, place  # noqa: E402
from e2e.vinput import VirtualInput  # noqa: E402

WIN_X, WIN_Y = 300, 200          # where the test window is put (frame top-left)


def focus(vi, out, c):
    """#14: hovering a taskbar icon must leave typing in the focused window.

    Hovers an app's button long enough for its window preview to open: the
    preview is what took the keyboard (a Wayland toplevel without a tooltip
    role), not only QML focus.
    """
    win = TestWindow()
    try:
        c.check(win.wait(lambda s: s["active"], 6), "test window opens focused")
        place(win.proc.pid, WIN_X, WIN_Y, out)
        vi.move_to(WIN_X + 320, WIN_Y + 220)
        vi.click()
        time.sleep(0.4)
        vi.type_text("before")
        c.check(win.wait(lambda s: s.get("typed") == "before"),
                f"typing reaches the window (got {win.state.get('typed')!r})")

        owner = active_window()
        c.check(owner != "", f"KWin reports an active window ({owner!r})")
        others = [b for b in task_buttons() if "WM-SHORTCUTS-E2E" not in b.name] or task_buttons()
        c.check(bool(others), f"an app button to hover ({[b.name[:20] for b in others]})")
        if not others:
            return
        x, y = others[0].centre
        vi.move_to(x, y)
        time.sleep(0.6)
        vi.move_to(x + 3, y + 2, steps=3)   # a real hover, not one motion event
        time.sleep(1.2)                     # the window preview is open now
        during = active_window()
        c.check(during == owner, f"the preview does not become the active window "
                                 f"(active while hovering: {during!r}, before: {owner!r})")
        vi.type_text("after")
        c.check(win.wait(lambda s: s.get("typed") == "beforeafter"),
                f"after hovering a task, typing still reaches the window "
                f"(got {win.state.get('typed')!r}, active={win.state.get('active')})")
    finally:
        vi.move_to(WIN_X + 320, WIN_Y + 220)   # off the taskbar: close its tooltip
        win.close()


def shortcut(vi, out, c):
    """Win+N activates the Nth task: on the active window's own task it minimizes, again restores."""
    win = TestWindow()
    try:
        c.check(win.wait(lambda s: s["active"], 6), "test window opens focused")
        time.sleep(1.0)                                  # its task button appears
        buttons = task_buttons()
        names = [b.name for b in buttons]
        index = next((i for i, n in enumerate(names) if "WM-SHORTCUTS-E2E" in n or n.lower().startswith("qml")), None)
        c.check(index is not None and index < 9, f"test window has a taskbar button among the first 9 ({names})")
        if index is None or index >= 9:
            return
        key = getattr(e, f"KEY_{index + 1}")
        for expect_active, what in ((False, "minimizes"), (True, "restores")):
            vi.key(e.KEY_LEFTMETA, True)
            vi.tap(key, after=0.1)
            vi.key(e.KEY_LEFTMETA, False)
            c.check(win.wait(lambda s: s["active"] == expect_active, 3),
                    f"Win+{index + 1} {what} the test window (active={win.state.get('active')})")
    finally:
        win.close()


CLOSE_SIZE = 32     # the close button, flush in a card's top-right corner (Windows 10)


def find_popup(im, button):
    """The preview popup above a task button in a screenshot: (left, top, right, bottom).

    The popup is opaque, borderless and made of exact greys (its background
    and lit cards) down to the taskbar; around it is anything else.
    """
    x, y, w, _ = button.rect
    row = y - 1                                      # the popup's bottom row, on the taskbar
    bg = im.getpixel((x + w // 2, row))
    grey = lambda p: p[0] == p[1] == p[2] and abs(p[0] - bg[0]) <= 40  # noqa: E731
    if not grey(bg):
        return None
    left, right = x + w // 2, x + w // 2
    while grey(im.getpixel((left - 1, row))):
        left -= 1
    while grey(im.getpixel((right + 1, row))):
        right += 1
    top = row
    while grey(im.getpixel((left + 3, top - 1))):
        top -= 1
    return left, top, right, row


def preview_popup(vi, button, out):
    """Hover a task button until its preview popup shows; return the popup's (left, top, right, bottom)."""
    x, y = button.centre
    vi.move_to(x, y)
    vi.move_to(x + 2, y + 1, steps=3)
    time.sleep(2.0)
    shot = out / "preview.png"
    screenshot(shot)
    found = find_popup(Image.open(shot).convert("RGB"), button)
    shot.unlink()
    return found or (0, 0, 0, 0)


def preview(vi, out, c):
    """Two test windows share one task button; click a preview, then close the other with its X."""
    first, second = TestWindow(), None
    try:
        c.check(first.wait(lambda s: s["active"], 6), "first test window opens focused")
        place(first.proc.pid, 120, 120, out, size=(1000, 600))
        second = TestWindow()
        c.check(second.wait(lambda s: s["active"], 6), "second test window opens focused")
        place(second.proc.pid, 700, 160, out, size=(500, 600))
        c.check(first.wait(lambda s: not s["active"], 3), "the first window is not active now")
        time.sleep(1.0)
        button = next((b for b in task_buttons()
                       if "WM-SHORTCUTS-E2E" in b.name or b.name.lower().startswith("qml")), None)
        c.check(button is not None, f"the test windows have a taskbar button ({[b.name[:20] for b in task_buttons()]})")
        if button is None:
            return
        left, top, right, bottom = preview_popup(vi, button, out)
        c.check(right - left > 300 and bottom - top > 120,
                f"the preview popup shows two cards ({left}, {top}, {right}, {bottom})")
        # Into the first card's thumbnail (the cards follow model order: first window first).
        vi.move_to(left + 30, bottom - 50, steps=8)
        time.sleep(0.5)
        vi.click()
        c.check(first.wait(lambda s: s["active"], 3),
                f"clicking the first preview activates its window (active={first.state.get('active')})")
        vi.move_to(960, 300, steps=8)
        time.sleep(0.8)

        left, top, right, bottom = preview_popup(vi, button, out)
        vi.move_to(right - 40, bottom - 50, steps=8)   # the second (last) card
        time.sleep(0.6)
        vi.move_to(right - CLOSE_SIZE // 2, top + CLOSE_SIZE // 2, steps=6)
        time.sleep(0.5)
        vi.click()
        try:
            second.proc.wait(timeout=4)
            closed = True
        except Exception:  # noqa: BLE001 — still running
            closed = False
        c.check(closed, "the second preview's close button closes its window")
        c.check(first.proc.poll() is None, "the first window stays open")
    finally:
        vi.move_to(960, 300)
        for win in (first, second):
            if win and win.proc.poll() is None:
                win.close()


def _diff(a, b):
    return max(abs(x - y) for x, y in zip(a, b))


def button_look(vi, out, button, name):
    """Screenshot the taskbar and measure one task button's Windows 10 look.

    Returns the tile colour (a corner of the button, away from the icon),
    the panel colour (just right of the last task), the colour of the 1 px
    gap at the button's far end, the running bar's extent on the bottom row
    (insets from the tile's ends), its thickness, the icon's bounding box,
    and a group's back button and seam colours next to the front tile's.
    Windows 10 at 100% (docs/STYLE.md): 48 px tiles 1 px apart.
    """
    shot = out / f"win10-{name}.png"
    screenshot(shot)
    im = Image.open(shot).convert("RGB")
    x, y, w, h = button.rect
    tile_w = w - 1                                   # the last column is the gap
    last = task_buttons()[-1]
    panel = im.getpixel((last.rect[0] + last.rect[2] + 12, y + 4))
    tile = im.getpixel((x + 2, y + 4))
    bottom = y + h - 1
    bar = im.getpixel((x + w // 2, bottom))
    on_bar = [i for i in range(tile_w) if _diff(im.getpixel((x + i, bottom)), bar) <= 12]
    left_inset, right_inset = (on_bar[0], tile_w - 1 - on_bar[-1]) if on_bar else (w, w)
    thickness = 0
    while thickness < h and _diff(im.getpixel((x + w // 2, bottom - thickness)), bar) <= 12:
        thickness += 1
    icon = [(i, j) for j in range(y + 3, bottom - 3) for i in range(x + 6, x + w - 6)
            if _diff(im.getpixel((i, j)), tile) > 40]
    box = (max(i for i, _ in icon) - min(i for i, _ in icon) + 1,
           max(j for _, j in icon) - min(j for _, j in icon) + 1) if icon else (0, 0)
    # The icon's distance from the tile's left and right ends.
    sides = (min(i for i, _ in icon) - x, x + tile_w - 1 - max(i for i, _ in icon)) if icon else (0, 0)
    back = round(tile_w / 16)                        # TaskIndicator.qml: backSize
    seam_x = x + tile_w - back - 1
    stack = {"front": im.getpixel((seam_x - 2, y + 4)), "seam": im.getpixel((seam_x, y + 4)),
             "back": im.getpixel((seam_x + 1, y + 4))}
    im.crop((x - 4, y - 4, x + w + 4, y + h)).resize(((w + 8) * 6, (h + 4) * 6), Image.NEAREST).save(
        out / f"win10-{name}-zoom.png")
    return {"panel": panel, "tile": tile, "gap": im.getpixel((x + w - 1, y + 4)), "bar": bar,
            "insets": (left_inset, right_inset), "thickness": thickness, "icon": box, "sides": sides,
            "stack": stack}


def win10(vi, out, c):
    """The Windows 10 task button: size, icon, running bar per state, tiles, group stack."""
    first, second = TestWindow(), None
    try:
        c.check(first.wait(lambda s: s["active"], 6), "test window opens focused")
        place(first.proc.pid, 300, 160, out, size=(800, 500))
        vi.move_to(960, 300)
        time.sleep(1.2)
        buttons = task_buttons()
        index = next((i for i, b in enumerate(buttons)
                      if "WM-SHORTCUTS-E2E" in b.name or b.name.lower().startswith("qml")), None)
        c.check(index is not None and index < 9, f"the test window has a taskbar button ({[b.name[:20] for b in buttons]})")
        if index is None or index >= 9:
            return
        button = buttons[index]
        x, y, w, h = button.rect
        c.check(w == round(h * 1.2) + 1, f"tiles are 1.2x the taskbar's height, plus a 1 px gap ({w} x {h})")

        active = button_look(vi, out, button, "active")
        icon = max(s for s in (16, 22, 24, 32, 48, 64) if s <= h * 0.6 + 0.5)   # LayoutMetrics.taskIconSize
        c.check(0 < max(active["icon"]) <= icon, f"the icon is at most {icon} px, a size icons are drawn at ({active['icon']})")
        # Centred on the tile, not on the tile and its gap (that put it 1 px
        # right: 14 and 12 px from a 50 px tile's ends). The icon's own
        # art may be 1 px off-centre.
        c.check(abs(active["sides"][0] - active["sides"][1]) <= 1,
                f"the icon is centred on the tile ({active['sides']} px from its ends)")
        c.check(active["insets"] == (0, 0), f"active: the bar spans the whole button (insets {active['insets']})")
        c.check(active["thickness"] == 2, f"active: the bar is 2 px thick ({active['thickness']})")
        c.check(_diff(active["tile"], active["panel"]) >= 8,
                f"active: the tile stands out from the panel ({active['tile']} vs {active['panel']})")
        c.check(_diff(active["gap"], active["panel"]) <= 2,
                f"active: 1 px of panel between it and the next button ({active['gap']})")

        vi.move_to(x + w // 2, y + h // 2, steps=8)      # clicking the active app minimizes it
        vi.click()
        c.check(first.wait(lambda s: not s["active"], 3), "clicking its button minimizes the test window")
        vi.move_to(960, 300, steps=8)
        # KWin's minimize animation passes over the taskbar (slower right
        # after plasmashell starts): wait until the panel shows again.
        for _ in range(10):
            time.sleep(1.0)
            idle = button_look(vi, out, button, "background")
            if _diff(idle["panel"], active["panel"]) <= 2:
                break
        inset = round(w / 12)
        c.check(all(abs(i - inset) <= 1 for i in idle["insets"]),
                f"background: the bar is inset {inset} px at both ends ({idle['insets']})")
        c.check(_diff(idle["tile"], idle["panel"]) <= 3, f"background: no tile ({idle['tile']} vs {idle['panel']})")
        c.check(_diff(idle["bar"], active["bar"]) <= 12, f"background: the bar keeps its colour ({idle['bar']})")

        vi.move_to(x + w // 2, y + h // 2, steps=8)
        time.sleep(0.6)
        hover = button_look(vi, out, button, "hover")
        c.check(hover["insets"] == (0, 0), f"hover: the bar stretches to the whole button ({hover['insets']})")
        c.check(_diff(hover["tile"], hover["panel"]) >= 5 and _diff(hover["tile"], active["tile"]) >= 3,
                f"hover: a tile between the panel and the active tile ({hover['tile']})")
        dark = sum(active["panel"]) < 3 * 128
        if dark:     # a light taskbar keeps the bar's colour
            c.check(sum(hover["bar"]) > sum(idle["bar"]), f"hover: the bar is lit too ({hover['bar']} vs {idle['bar']})")
        vi.click()
        c.check(first.wait(lambda s: s["active"], 3), "clicking it again restores the test window")
        vi.move_to(960, 300, steps=8)
        time.sleep(1.0)                                  # the preview popup closes
        second = TestWindow()
        c.check(second.wait(lambda s: s["active"], 6), "a second test window opens focused")
        place(second.proc.pid, 600, 220, out, size=(600, 400))
        time.sleep(1.2)
        button = next(b for b in task_buttons() if "WM-SHORTCUTS-E2E" in b.name or b.name.lower().startswith("qml"))
        grouped = button_look(vi, out, button, "group")
        s = grouped["stack"]
        if dark:
            c.check(sum(s["seam"]) < sum(s["back"]) < sum(s["front"]),
                    f"group: a darker back button behind a darker seam ({s})")
        else:        # light: only the seam is marked on the tile
            c.check(sum(s["seam"]) < sum(s["front"]) and _diff(s["back"], s["front"]) <= 2,
                    f"group: a seam in front of the back button ({s})")
        c.check(sum(s["seam"]) > sum(grouped["panel"]) or not dark,
                f"group: the seam is a darkened tile, not a black line ({s['seam']} vs panel {grouped['panel']})")

        group_popup(vi, out, c, button, first)
    finally:
        vi.move_to(960, 300)
        for win in (first, second):
            if win and win.proc.poll() is None:
                win.close()


def group_popup(vi, out, c, button, first):
    """The preview popup of a two-window group (the second window active).

    Windows 10: an opaque, borderless popup of exact greys; a card lit to
    the popup's edge, 8 px below its thumbnail; the close button a 32 px
    square flush in the card's top-right corner; the whole card clickable.
    """
    x, y, w, h = button.rect
    vi.move_to(x + w // 2, y + h // 2, steps=8)
    time.sleep(2.5)                                  # the thumbnails play and the cards take their shape
    shot = out / "win10-preview.png"
    screenshot(shot)
    im = Image.open(shot).convert("RGB")
    found = find_popup(im, button)
    c.check(found is not None, f"popup: opaque grey down to the taskbar ({im.getpixel((x + w // 2, y - 1))})")
    if found is None:
        return
    left, top, right, row = found
    bg = im.getpixel((x + w // 2, row))

    # Light the first card: its extent is then one colour along the bottom row.
    vi.move_to(left + 40, row - 60, steps=8)
    time.sleep(0.8)
    shot = out / "win10-preview-card.png"
    screenshot(shot)
    im = Image.open(shot).convert("RGB")
    lit = im.getpixel((left + 2, row))
    card_right = left
    while im.getpixel((card_right + 1, row)) == lit:
        card_right += 1
    mid = (left + card_right) // 2
    below = 0                                        # rows under the thumbnail, the popup's last one included
    while im.getpixel((mid, row - below)) == lit:
        below += 1
    c.check(below == 8, f"popup: the thumbnail ends 8 px above the popup's bottom ({below} px; the popup "
            f"spans {left}..{right} x {top}..{row}, the first card ends at {card_right})")
    above = 0                                        # the title band, at a column clear of title and close button
    while im.getpixel((card_right - 36, top + above)) == lit:
        above += 1
    c.check(above == 33, f"popup: the thumbnail starts 33 px below the card's top (a 32 px title band) ({above} px)")
    c.check(_diff(lit, bg) >= 5, f"popup: the hovered card is lit to the popup's edge ({lit} vs {bg})")

    # The close button: hovered, a red 32 px square in the card's corner,
    # still red in its outermost pixels (which lie outside the card's item).
    for name, (px, py) in (("close", (card_right - 16, top + 16)), ("close-top", (card_right - 16, top + 1)),
                           ("close-right", (card_right - 1, top + 16)), ("close-corner", (card_right, top))):
        vi.move_to(px, py, steps=6)
        time.sleep(0.3)                              # before its "Close window" tooltip covers its lower part
        shot = out / f"win10-preview-{name}.png"
        screenshot(shot)
        im = Image.open(shot).convert("RGB")
        red = [(i, j) for i in range(card_right - 40, card_right + 4) for j in range(top - 2, top + 40)
               if im.getpixel((i, j))[0] > 150 and im.getpixel((i, j))[1] < 100]
        box = (min(i for i, _ in red), min(j for _, j in red), max(i for i, _ in red), max(j for _, j in red)) if red else None
        if name == "close":
            c.check(box == (card_right - 31, top, card_right, top + 31),
                    f"popup: the close button is a red 32 px square flush in the card's corner "
                    f"({box}, card corner {card_right}, {top})")
        else:    # its "Close window" tooltip, still up from the first hover, may cover its lower part
            c.check(box is not None and box[:3] == (card_right - 31, top, card_right),
                    f"popup ({name}): the close button is still red with the pointer in its outer pixels ({box})")
    im.crop((left - 4, top - 4, right + 5, row + 3)).resize(((right - left + 9) * 3, (row - top + 7) * 3),
                                                             Image.NEAREST).save(out / "win10-preview-zoom.png")

    # The card's bottom padding is part of the card: clicking it activates the window.
    vi.move_to(left + 40, row - 3, steps=6)
    time.sleep(0.4)
    vi.click()
    c.check(first.wait(lambda s: s["active"], 3),
            f"popup: clicking the card's bottom padding activates its window (active={first.state.get('active')})")


SCENARIOS = {"focus": focus, "shortcut": shortcut, "preview": preview, "win10": win10}


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--out", type=pathlib.Path, default=pathlib.Path("icontasks-e2e"))
    parser.add_argument("scenarios", nargs="*", metavar="SCENARIO", help=" ".join(SCENARIOS))
    args = parser.parse_args()
    unknown = [s for s in args.scenarios if s not in SCENARIOS]
    if unknown:
        parser.error(f"unknown scenario(s): {', '.join(unknown)}")
    args.out = args.out.resolve()
    args.out.mkdir(parents=True, exist_ok=True)

    failed = []
    with a11y.enabled():
        time.sleep(2)
        vi = VirtualInput()
        try:
            for name in args.scenarios or list(SCENARIOS):
                for attempt in (1, 2):
                    print(f"scenario {name}" + (" (retry)" if attempt == 2 else ""))
                    vi.announce()
                    checks = Checks()
                    try:
                        SCENARIOS[name](vi, args.out, checks)
                    except Exception as ex:  # noqa: BLE001 — report, then retry
                        checks.check(False, f"{name} raised {ex!r}")
                    if not checks.failures:
                        break
                else:
                    failed.append(name)
        finally:
            vi.close()

    print(f"FAILED: {', '.join(failed)}" if failed else "ALL PASSED")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
