#!/bin/bash
# ───────────────────────────────────────────────────────────────────
#  install-mdl2-glyphs.sh — Windows 10's own glyphs for the Start menu
#
#  The Start menu draws its rail and power-menu glyphs itself
#  (code/glyphs.js), in the style of Segoe MDL2 Assets, Windows 10's icon
#  font. That font is Microsoft's and is never shipped here. If you have
#  its glyphs as SVG files (exported from your own Windows copy, one per
#  code point, named like uniE7E8_SegoeMDL2Assets.svg), this copies the
#  ones the menu uses to ~/.local/share/windows-modern/glyphs/, in white
#  and black (the menu's text colours in dark and light mode). The menu
#  uses them where present and its own drawings elsewhere.
#
#  Usage:  scripts/install-mdl2-glyphs.sh DIR      install from DIR
#          scripts/install-mdl2-glyphs.sh --remove  back to the drawings
# ───────────────────────────────────────────────────────────────────
set -euo pipefail

DEST="${XDG_DATA_HOME:-$HOME/.local/share}/windows-modern/glyphs"

# The menu's glyph names and the Segoe MDL2 Assets code points Windows 10's
# Start draws them with.
declare -A CODES=(
    [menu]=E700        # GlobalNavigationButton
    [download]=E118    # Download (the font's older code)
    [folder]=EC50      # FileExplorer
    [settings]=E115    # Settings (the font's older code; E713 in newer ones)
    [power]=E7E8       # PowerButton
    [sleep]=E708       # QuietHours (the power menu's moon)
    [restart]=F83E     # RestartUpdate
    [user]=E77B        # Contact
    [document]=E8A5    # Document
)

if [ "${1:-}" = "--remove" ]; then
    rm -rf "$DEST"
    echo "Removed $DEST: the Start menu draws its own glyphs again."
    exit 0
fi

SRC="${1:?usage: $0 DIR | --remove}"
[ -d "$SRC" ] || { echo "$SRC is not a folder" >&2; exit 1; }

mkdir -p "$DEST"
found=0
for name in "${!CODES[@]}"; do
    code="${CODES[$name]}"
    file="$SRC/uni${code}_SegoeMDL2Assets.svg"
    if [ ! -f "$file" ]; then
        echo "  - $name ($code): not in $SRC, the menu keeps its drawing"
        rm -f "$DEST/$name-white.svg" "$DEST/$name-black.svg"
        continue
    fi
    sed 's/currentColor/#FFFFFF/g' "$file" > "$DEST/$name-white.svg"
    sed 's/currentColor/#000000/g' "$file" > "$DEST/$name-black.svg"
    echo "  ✓ $name ($code)"
    found=$((found + 1))
done
echo "$found glyphs in $DEST. Close and reopen the Start menu to see them."
