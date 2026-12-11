#!/usr/bin/env python3
"""Runs inside the nested session started by tests/hidpi/session.py.

Sets the output's scale, starts plasmashell, then drives the scenarios
(pointer and keyboard through bin/wm-ei, screenshots through bin/wm-shot).
Coordinates are logical pixels; screenshots are device pixels.
"""

import os
import pathlib
import subprocess
import sys
import time

WORK = pathlib.Path(os.environ["WM_HIDPI_WORK"])
OUT = pathlib.Path(os.environ["WM_HIDPI_OUT"])
SCALE = float(os.environ["WM_HIDPI_SCALE"])
SCENARIO = os.environ.get("WM_HIDPI_SCENARIO", "all")
BIN = WORK / "bin"


class Input:
    def __init__(self):
        self.p = subprocess.Popen([str(BIN / "wm-ei")], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)

    def send(self, line):
        self.p.stdin.write(line + "\n")
        self.p.stdin.flush()
        self.p.stdout.readline()

    def move(self, x, y):
        self.send(f"move {x} {y}")

    def click(self, x, y, button=272):
        self.move(x, y)
        time.sleep(0.15)
        self.send(f"click {button}")

    def key(self, code):
        self.send(f"key {code}")


def shot(name, settle=0.8):
    time.sleep(settle)
    subprocess.run([str(BIN / "wm-shot"), str(OUT / f"{name}.png")])


def screen_size():
    from PIL import Image
    shot("_probe", 0)
    w, h = Image.open(OUT / "_probe.png").size
    (OUT / "_probe.png").unlink()
    return w / SCALE, h / SCALE


def main():
    subprocess.run(["kscreen-doctor", f"output.1.scale.{SCALE:g}"], capture_output=True)
    time.sleep(1)
    log = open(OUT / "plasmashell.log", "w")
    shell = subprocess.Popen(["plasmashell", "--no-respawn"], stdout=log, stderr=subprocess.STDOUT)
    time.sleep(12)
    w, h = screen_size()
    print(f"logical screen {w:.1f} x {h:.1f}", flush=True)
    inp = Input()
    inp.move(w / 2, h / 2)
    shot("desktop")
    scenarios = {k: v for k, v in SCENARIOS.items() if SCENARIO in ("all", k)}
    for name, run in scenarios.items():
        try:
            run(inp, w, h)
        except Exception as e:  # keep going: one broken scenario should not hide the others
            print(f"scenario {name} failed: {e}", flush=True)
        inp.key(1)  # Escape
        inp.move(w / 2, h / 2)
        time.sleep(0.6)
    shell.terminate()
    shell.wait(10)


def panel_y(h):
    return h - 21


def hover_task(inp, w, h):
    inp.move(80, panel_y(h))
    shot("task-hover", 0.6)
    shot("task-tooltip", 1.6)


def start(inp, w, h):
    inp.click(24, panel_y(h))
    shot("start", 1.5)


def clock(inp, w, h):
    inp.click(w - 80, panel_y(h))
    shot("calendar", 1.5)


def tray(inp, w, h):
    inp.click(w - 208, panel_y(h))
    shot("tray-overflow", 1.5)
    inp.key(1)
    time.sleep(0.5)
    inp.click(w - 148, panel_y(h))
    shot("tray-volume", 1.5)
    inp.key(1)
    time.sleep(0.5)
    inp.click(w - 182, panel_y(h))
    shot("tray-network", 1.5)


def menus(inp, w, h):
    inp.click(w / 2, h / 3, 273)
    shot("desktop-menu", 1.2)
    inp.key(1)
    time.sleep(0.5)
    inp.click(80, panel_y(h), 273)
    shot("task-menu", 1.2)


def notification(inp, w, h):
    subprocess.run(["notify-send", "-a", "Windows Modern", "Blur check", "A notification at a fractional scale"])
    shot("notification", 1.5)


def osd(inp, w, h):
    subprocess.run(["gdbus", "call", "--session", "--dest", "org.kde.plasmashell", "--object-path", "/org/kde/osdService",
                    "--method", "org.kde.osdService.volumeChanged", "40", "100"], capture_output=True)
    shot("osd", 0.6)


def alttab(inp, w, h):
    qml = "/usr/lib64/qt6/bin/qml"
    path = WORK / "Window.qml"
    path.write_text("import QtQuick\nWindow { width: 640; height: 400; visible: true; color: \"#2d5f8a\"; title: \"Test\" }\n")
    wins = [subprocess.Popen([qml, str(path)]) for _ in range(2)]
    time.sleep(2.5)
    inp.send("keydown 56")
    inp.key(15)
    shot("alttab", 1.2)
    inp.send("keyup 56")
    time.sleep(0.5)
    shot("windows", 0.5)
    for p in wins:
        p.kill()


def showdesktop(inp, w, h):
    inp.move(w - 2, panel_y(h))
    shot("showdesktop-hover", 0.8)


def qtapp(inp, w, h):
    """Themed icons and frames in a Qt Widgets window, with each style."""
    for style in ("windowsmodern", "kvantum"):
        env = dict(os.environ, QT_STYLE_OVERRIDE=style)
        p = subprocess.Popen([str(BIN / "iconwindow")], env=env)
        time.sleep(3)
        shot(f"qtapp-{style}", 0.5)
        p.kill()
        p.wait()
        time.sleep(0.5)


SCENARIOS = {"qtapp": qtapp, "hover": hover_task, "start": start, "clock": clock, "tray": tray, "menus": menus,
             "notification": notification, "osd": osd, "alttab": alttab, "showdesktop": showdesktop}

if __name__ == "__main__":
    sys.exit(main())
