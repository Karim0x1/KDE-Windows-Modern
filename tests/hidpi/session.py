#!/usr/bin/env python3
"""A Plasma session at a fractional scale, in a nested KWin, to see blur.

Runs a headless KWin (`--virtual`) scaled to SCALE (175% by default, the
laptop's), with plasmashell on a copy of your Plasma configuration and the
repository's applets, desktop themes, icons, Kvantum theme and C++ plugins
(from their build folders) in place of the installed ones. Nothing touches
the running session: the nested session has its own D-Bus, config, data
and cache folders, and its own input (KWin's EIS interface, tests/hidpi/
wm-ei.c) and screenshots (ScreenShot2, at native resolution).

Usage: tests/hidpi/session.py OUT_DIR [--scale 1.75] [--size 3840x2160]
                              [--scenario all|desktop|start|clock|tray|...]
Writes OUT_DIR/<scenario>.png (device pixels) and OUT_DIR/journal.txt.
Build the C++ parts first (kdecoration/build, the applets' build/).
"""

import argparse
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile
import time

HERE = pathlib.Path(__file__).resolve().parent
REPO = HERE.parents[1]
CONFIG_FILES = ["kdeglobals", "kwinrc", "plasmarc", "plasmashellrc", "plasma-org.kde.plasma.desktop-appletsrc",
                "kcminputrc", "kxkbrc", "plasma-localerc", "ksplashrc", "kscreenlockerrc", "breezerc",
                "plasmanotifyrc", "kservicemenurc", "kiorc", "kded6rc", "plasma-welcomerc"]
APPLETS = ["org.kde.windowsmodern.digitalclock", "org.kde.windowsmodern.startmenu", "org.kde.windowsmodern.showdesktop",
           "org.kde.windowsmodern.search", "org.kde.windowsmodern.taskview"]
PLUGIN_DIRS = [REPO / "kdecoration/build/plugins", REPO / "kvantum-style/build/plugins",
               REPO / "plasma/applets/org.kde.windowsmodern.icontasks/build/lib",
               REPO / "plasma/applets/org.kde.windowsmodern.systemtray/build/lib"]


def build_tools(work):
    """wm-ei (input) and wm-shot (screenshots), compiled into work/bin."""
    bin_dir = work / "bin"
    bin_dir.mkdir(exist_ok=True)
    flags = subprocess.run(["pkg-config", "--cflags", "--libs", "libei-1.0", "gio-2.0", "gio-unix-2.0"],
                           capture_output=True, text=True, check=True).stdout.split()
    subprocess.run(["gcc", "-O1", "-o", str(bin_dir / "wm-ei"), str(HERE / "wm-ei.c"), *flags], check=True)
    qt = subprocess.run(["pkg-config", "--cflags", "--libs", "Qt6DBus", "Qt6Gui"],
                        capture_output=True, text=True, check=True).stdout.split()
    subprocess.run(["g++", "-std=c++17", "-fPIC", "-O1", "-o", str(bin_dir / "wm-shot"), str(HERE / "wm-shot.cpp"), *qt],
                   check=True)
    widgets = subprocess.run(["pkg-config", "--cflags", "--libs", "Qt6Widgets"], capture_output=True, text=True,
                             check=True).stdout.split()
    subprocess.run(["g++", "-std=c++17", "-fPIC", "-O1", "-o", str(bin_dir / "iconwindow"),
                    str(HERE / "iconwindow.cpp"), *widgets], check=True)
    return bin_dir


def prepare(work):
    """Config, data and runtime folders for the nested session."""
    home = pathlib.Path.home()
    config, data = work / "config", work / "data"
    for d in (config, data, work / "cache", work / "runtime"):
        d.mkdir(parents=True, exist_ok=True)
    (work / "runtime").chmod(0o700)
    for name in CONFIG_FILES:
        if (home / ".config" / name).exists():
            shutil.copy(home / ".config" / name, config / name)
    # Kvantum: the repository's theme.
    (config / "Kvantum").mkdir(exist_ok=True)
    (config / "Kvantum/kvantum.kvconfig").write_text("[General]\ntheme=Windows-modern\n")
    shutil.copytree(REPO / "Kvantum/Windows-modern", config / "Kvantum/Windows-modern", dirs_exist_ok=True)
    # Data: the repository's packages over the installed ones (XDG_DATA_HOME
    # comes first); fonts are found through XDG_DATA_HOME only.
    plasma = data / "plasma"
    for applet in APPLETS:
        shutil.copytree(REPO / "plasma/applets" / applet, plasma / "plasmoids" / applet, dirs_exist_ok=True)
    for theme in (REPO / "plasma/desktoptheme").iterdir():
        shutil.copytree(theme, plasma / "desktoptheme" / theme.name, dirs_exist_ok=True)
    shutil.copytree(REPO / "icons/windows-modern", data / "icons/windows-modern", dirs_exist_ok=True)
    shutil.copytree(REPO / "plasma/windowswitcher", data / "kwin/tabbox", dirs_exist_ok=True)
    shutil.copytree(REPO / "color-schemes", data / "color-schemes", dirs_exist_ok=True)
    if (home / ".local/share/fonts").exists() and not (data / "fonts").exists():
        (data / "fonts").symlink_to(home / ".local/share/fonts")
    # The tools may use KWin's restricted interfaces.
    apps = data / "applications"
    apps.mkdir(exist_ok=True)
    for tool, interface in (("wm-ei", "org.kde.KWin.EIS.RemoteDesktop"), ("wm-shot", "org.kde.KWin.ScreenShot2")):
        (apps / f"{tool}.desktop").write_text(
            f"[Desktop Entry]\nType=Application\nName={tool}\nExec={work / 'bin' / tool}\nNoDisplay=true\n"
            f"X-KDE-DBUS-Restricted-Interfaces={interface}\n")
    return config, data


def run(args):
    work = pathlib.Path(tempfile.mkdtemp(prefix="wm-hidpi-"))
    out = pathlib.Path(args.out).resolve()
    out.mkdir(parents=True, exist_ok=True)
    build_tools(work)
    config, data = prepare(work)
    width, height = args.size.split("x")
    system_plugins = subprocess.run(["qtpaths6", "--query", "QT_INSTALL_PLUGINS"], capture_output=True,
                                    text=True).stdout.strip()
    env = {k: v for k, v in os.environ.items() if k not in ("WAYLAND_DISPLAY", "DISPLAY", "DBUS_SESSION_BUS_ADDRESS")}
    env.update(XDG_CONFIG_HOME=str(config), XDG_DATA_HOME=str(data), XDG_CACHE_HOME=str(work / "cache"),
               XDG_RUNTIME_DIR=str(work / "runtime"),
               XDG_DATA_DIRS=f"{pathlib.Path.home() / '.local/share'}:/usr/local/share:/usr/share",
               QT_PLUGIN_PATH=":".join([*(str(p) for p in PLUGIN_DIRS if p.exists()), system_plugins]),
               WM_HIDPI_WORK=str(work), WM_HIDPI_OUT=str(out), WM_HIDPI_SCALE=str(args.scale),
               WM_HIDPI_SCENARIO=args.scenario, QT_QPA_PLATFORMTHEME="kde")
    inner = [sys.executable, str(HERE / "scenarios.py")]
    with open(out / "kwin.log", "w") as log:
        subprocess.run(["dbus-run-session", "--", "kwin_wayland", "--virtual", "--no-lockscreen", "--width", width,
                        "--height", height, "--exit-with-session", " ".join(inner)],
                       env=env, stdout=log, stderr=subprocess.STDOUT, timeout=args.timeout)
    if not args.keep:
        shutil.rmtree(work, ignore_errors=True)
    print(f"screenshots in {out}")


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("out")
    p.add_argument("--scale", default="1.75")
    p.add_argument("--size", default="3840x2160")
    p.add_argument("--scenario", default="all")
    p.add_argument("--timeout", type=int, default=240)
    p.add_argument("--keep", action="store_true", help="keep the session's folders")
    run(p.parse_args())
