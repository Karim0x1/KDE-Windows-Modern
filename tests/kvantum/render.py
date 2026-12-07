#!/usr/bin/env python3
"""Render Qt's controls with the repository's Kvantum theme, offscreen, in
an isolated config (the session is untouched): rest, hovered and pressed
states, one PNG each, for the light and the dark variant.

Usage: tests/kvantum/render.py OUT_DIR [--theme-dir DIR]
Exit 77 when Kvantum, g++ or Qt 6's Widgets and Test headers are missing.
"""
import argparse
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
REPO = HERE.parents[1]


def build(tmp):
    """Build controls.cpp (Qt Widgets, as Dolphin and Kate are) into tmp."""
    try:
        flags = subprocess.run(["pkg-config", "--cflags", "--libs", "Qt6Widgets", "Qt6Test"],
                               capture_output=True, text=True, check=True).stdout.split()
    except (OSError, subprocess.CalledProcessError):
        return None
    exe = pathlib.Path(tmp) / "controls"
    r = subprocess.run(["g++", "-std=c++17", "-fPIC", "-O0", "-o", str(exe), str(HERE / "controls.cpp"), *flags],
                       capture_output=True, text=True)
    if r.returncode != 0:
        print(r.stderr[-2000:])
        return None
    return exe


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("out", type=pathlib.Path)
    ap.add_argument("--theme-dir", type=pathlib.Path, default=REPO / "Kvantum/Windows-modern")
    args = ap.parse_args()
    if not any(pathlib.Path(p).exists() for p in (
            "/usr/lib64/qt6/plugins/styles/libkvantum.so", "/usr/lib/qt6/plugins/styles/libkvantum.so")):
        print("Kvantum not installed — skipped")
        return 77
    build_dir = tempfile.TemporaryDirectory()
    exe = build(build_dir.name)
    if exe is None:
        print("could not build controls.cpp (g++, Qt 6 Widgets/Test) — skipped")
        return 77
    for variant, theme in (("light", "Windows-modern"), ("dark", "Windows-modernDark")):
        out = (args.out / variant).resolve()
        out.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory() as tmp:
            tmp = pathlib.Path(tmp)
            kv = tmp / ".config/Kvantum"
            shutil.copytree(args.theme_dir, kv / "Windows-modern")
            (kv / "kvantum.kvconfig").write_text(f"[General]\ntheme={theme}\n")
            # Kvantum reads ~/.config/Kvantum from HOME, not XDG_CONFIG_HOME.
            env = dict(os.environ, HOME=str(tmp), XDG_CONFIG_HOME=str(tmp / ".config"), XDG_CACHE_HOME=str(tmp / "cache"),
                       QT_QPA_PLATFORM="offscreen", QT_STYLE_OVERRIDE="kvantum", QT_QPA_PLATFORMTHEME="")
            r = subprocess.run([str(exe), "-style", "kvantum"], cwd=out,
                               env=env, capture_output=True, text=True, timeout=120)
            if r.returncode != 0:
                print(r.stdout[-2000:], r.stderr[-2000:])
                return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
