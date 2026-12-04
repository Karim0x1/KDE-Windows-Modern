#!/bin/bash
# ───────────────────────────────────────────────────────────────────
#  install-decoration.sh — the window decoration (C++ KDecoration3 plugin)
#
#  Builds kdecoration/ as the user, installs the plugin into Qt's plugin
#  directory (pkexec), and selects it in KWin. The decoration chosen
#  before is kept in the backup directory, for uninstall.sh.
#
#  KWin keeps a decoration plugin it has loaded: a reinstalled .so shows
#  after the next login.
# ───────────────────────────────────────────────────────────────────
# shellcheck source=scripts/install-lib.sh
source "$(dirname "$0")/install-lib.sh"

src="$SRC_DIR/kdecoration"
build="$src/build"
plugin_id="org.kde.windowsmodern.decoration"
backup="$HOME/.local/share/windows-modern/backup/kwin-decoration"

info "Installing the window decoration (C++)..."

if ! qt_plugin_dir="$(bash "$SRC_DIR/scripts/qt-plugin-dir.sh")"; then
    err "Cannot find the Qt 6 plugin directory (is Plasma 6 installed?)."
    exit 1
fi

step "Building"
if ! { cmake -S "$src" -B "$build" -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr > /dev/null \
       && cmake --build "$build" --parallel "$(nproc)" 2>&1 | tail -2; }; then
    err "Build failed — missing build dependencies (kdecoration-devel) or compiler."
    exit 1
fi
so="$build/plugins/org.kde.kdecoration3/$plugin_id.so"
[ -f "$so" ] || { err "The build produced no plugin ($so)."; exit 1; }

step "Installing the plugin"
# install = a new inode: a running KWin keeps its mapping of the old file.
pkexec install -m 644 -D "$so" "$qt_plugin_dir/org.kde.kdecoration3/$plugin_id.so" \
    || { err "Could not install the plugin (password dialog cancelled?)."; exit 1; }

step "Selecting it in KWin"
current="$(kreadconfig6 --file kwinrc --group org.kde.kdecoration2 --key library)"
if [ "$current" != "$plugin_id" ]; then
    mkdir -p "$(dirname "$backup")"
    {
        echo "library=$current"
        echo "theme=$(kreadconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme)"
    } > "$backup"
fi
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library "$plugin_id"
kwin_reconfigure
info "Window decoration installed."
