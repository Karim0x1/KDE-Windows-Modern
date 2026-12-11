#!/bin/bash
# ───────────────────────────────────────────────────────────────────
#  install-kvantumstyle.sh — Windows Modern's build of Kvantum
#
#  Kvantum's style plugin with the patches in kvantum-style/patches/
#  (sharp, even frames at fractional scales such as 125%, 150%, 175%),
#  under its own name: "windowsmodern" / "windowsmodern-dark". It reads
#  the same Kvantum themes (~/.config/Kvantum); the stock Kvantum stays
#  installed, so a Kvantum update cannot replace it. Built as the user,
#  installed into Qt's plugin directory (pkexec), then selected as the
#  Application Style. Apps started afterwards use it.
# ───────────────────────────────────────────────────────────────────
# shellcheck source=scripts/install-lib.sh
source "$(dirname "$0")/install-lib.sh"

info "Installing the widget style (Kvantum, Windows Modern build)..."

if ! qt_plugin_dir="$(bash "$SRC_DIR/scripts/qt-plugin-dir.sh")"; then
    err "Cannot find the Qt 6 plugin directory (is Plasma 6 installed?)."
    exit 1
fi
if [ ! -f "$SRC_DIR/third_party/kvantum/Kvantum/style/Kvantum.cpp" ] && [ -d "$SRC_DIR/.git" ]; then
    step "Fetching Kvantum's sources (third_party/kvantum)"
    git -C "$SRC_DIR" submodule update --init third_party/kvantum \
        || { err "Could not fetch third_party/kvantum."; exit 1; }
fi

step "Building"
so="$(bash "$SRC_DIR/kvantum-style/build.sh")" || { err "Build failed."; exit 1; }

step "Installing the plugin"
# install = a new inode: running apps keep their mapping of the old file.
pkexec install -m 644 -D "$so" "$qt_plugin_dir/styles/$KVANTUM_STYLE_PLUGIN" \
    || { err "Could not install the plugin (password dialog cancelled?)."; exit 1; }

is_batch || apply_kvantum_engine "$(kvantum_variant)"
info "Widget style installed: apps opened from now on use it."
