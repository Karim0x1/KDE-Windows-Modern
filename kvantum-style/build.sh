#!/bin/bash
# ───────────────────────────────────────────────────────────────────
#  kvantum-style/build.sh — builds Windows Modern's Kvantum style plugin
#
#  Kvantum's style (third_party/kvantum, pinned to a release) with the
#  patches in patches/, built as the user into kvantum-style/build/.
#  Prints the plugin's path: build/plugins/styles/libwindowsmodern.so,
#  a Qt style plugin whose keys are "windowsmodern" and
#  "windowsmodern-dark" (README.md).
# ───────────────────────────────────────────────────────────────────
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
upstream="$here/../third_party/kvantum/Kvantum"
build="$here/build"
src="$build/src"

if [ ! -f "$upstream/style/Kvantum.cpp" ]; then
    echo "third_party/kvantum is empty: run git submodule update --init third_party/kvantum" >&2
    exit 1
fi

# A fresh patched copy whenever the sources or the patches changed.
stamp="$(cd "$upstream" && git rev-parse HEAD 2>/dev/null || echo unknown) $(cat "$here"/patches/*.patch | sha256sum | cut -c1-16)"
if [ "$(cat "$build/stamp" 2>/dev/null)" != "$stamp" ]; then
    rm -rf "$src" "$build/cmake"
    mkdir -p "$src"
    cp -r "$upstream/." "$src/"
    for p in "$here"/patches/*.patch; do
        patch -s -p2 -d "$src" < "$p"
    done
    echo "$stamp" > "$build/stamp"
fi

log="$build/build.log"
if ! { cmake -S "$src" -B "$build/cmake" -DCMAKE_BUILD_TYPE=Release > "$log" 2>&1 \
       && cmake --build "$build/cmake" --target kvantum --parallel "$(nproc)" >> "$log" 2>&1; }; then
    tail -30 "$log" >&2
    echo "Build failed (missing qt6-qtsvg-devel, kf6-kwindowsystem-devel or libX11-devel?): $log" >&2
    exit 1
fi
mkdir -p "$build/plugins/styles"
install -m 644 "$build/cmake/style/libkvantum.so" "$build/plugins/styles/libwindowsmodern.so"
echo "$build/plugins/styles/libwindowsmodern.so"
