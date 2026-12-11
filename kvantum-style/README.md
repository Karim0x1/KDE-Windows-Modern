# Windows Modern's build of Kvantum

Kvantum's Qt style plugin (`../third_party/kvantum`, pinned to a release)
with these patches, built by `build.sh` into `build/plugins/styles/libwindowsmodern.so`:

- `patches/0001-device-pixels.patch` — at fractional scales (125%, 150%,
  175%), frames, interiors and elements are drawn in whole screen pixels,
  so 1 px borders are equally thick on every side and nothing is smoothed.
- `patches/0003-menu-column.patch` — menus put check marks and icons in one
  column, there only when an item shows an icon or can be checked (no
  empty gap with "Show icons in menus" off).
- `patches/0004-qtquick-spinbox.patch` — QtQuick spin boxes (System
  Settings) tall enough for their number, which starts off the border.
- `patches/0002-own-style-name.patch` — the style keys are `windowsmodern`
  and `windowsmodern-dark`, so the plugin installs beside the stock Kvantum.

Install: `./install.sh kvantumstyle` (needs `qt6-qtsvg-devel`,
`kf6-kwindowsystem-devel`, `libX11-devel`). See docs/STYLE.md, "Windows
Modern's build of Kvantum". Kvantum is GPL-3.0, by Pedram Pourang (Tsu Jan).
