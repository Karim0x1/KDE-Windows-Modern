# Windows Modern window decoration (C++)

Windows 10's title bar, 1 px border and shadow as a KWin decoration plugin
(KDecoration3, Plasma 6.3 and later). It draws what the Aurorae theme in
`aurorae/` draws, pixel for pixel when a window is restored, and adds what
an SVG theme cannot do:

- **The title bar follows each window's colours.** KWin hands every window
  the colours of its colour scheme: the global one, the one an app chose
  for its window (KDE apps with a colour scheme menu), or one forced by a
  window rule (*Window Rules → Titlebar color scheme*). The caption is the
  window's background (`QPalette::Window`), so the title bar runs on into
  the window, and the title and glyphs its text colour; the scheme's
  `[WM]` title bar colours (one colour for every window) are not used.
  Only the border and the close button's red are fixed, as on Windows 10.
- **Maximized windows as on Windows 10:** buttons lit over 21 rows and
  drawn 2 px short of the screen's right edge, while the screen's corner
  pixels still hit Close (top right) and the window menu (top left).
- **Hover fades in over 150 ms and out over 200 ms.**
- **A window that can only minimize or only maximize** shows both
  buttons, the other one disabled.

The measurements and the reasons behind them are in `docs/STYLE.md`
(*Aurorae Window Decoration* and *C++ Window Decoration*).

## Files

| File | What it does |
|---|---|
| `metrics.h` | Every size and fixed colour, measured in a Windows 10 VM at 100% |
| `decoration.cpp` | The frame: borders, caption, title, button placement, shadow choice |
| `button.cpp` | Caption buttons: hover light and fade, Windows 10's glyphs, the close cross |
| `shadow.cpp` | Windows 10's shadow, built from `scripts/theme/win10-shadow.json` |
| `glyphs/*.svg` | Buttons Windows 10 does not have (keep above, shade, help...), drawn in white |
| `windowsmodern.json` | Plugin metadata (name, KDecoration3 options) |
| `resources.qrc` | Puts the shadow data and the glyphs inside the plugin |

## Build, try, install

Build dependencies (Fedora): `kdecoration-devel kf6-kguiaddons-devel
kf6-kcoreaddons-devel qt6-qtsvg-devel extra-cmake-modules`
(`./install.sh deps` installs them).

```sh
cmake -S kdecoration -B kdecoration/build -DCMAKE_BUILD_TYPE=Release
cmake --build kdecoration/build
```

The plugin lands in `kdecoration/build/plugins/org.kde.kdecoration3/`.

**KWin keeps a decoration plugin it has loaded until logout**, so a
reinstalled plugin changes nothing in the running session. Try changes in
a nested KWin, which loads the plugin from the build folder and leaves the
real session alone:

```sh
cfg=$(mktemp -d); cp ~/.config/kwinrc ~/.config/kdeglobals "$cfg"
kwriteconfig6 --file "$cfg/kwinrc" --group org.kde.kdecoration2 \
    --key library org.kde.windowsmodern.decoration
XDG_CONFIG_HOME=$cfg QT_PLUGIN_PATH=$PWD/kdecoration/build/plugins \
    dbus-run-session -- kwin_wayland --socket wm-deco --width 1000 --height 640 \
    --exit-with-session konsole
```

Start test windows from the nested Konsole. The nested KWin's own
screenshots miss hover; capture hover from the real screen.

To see a fractional scale (175%), the windowed KWin above won't do: it
stays at scale 1 whatever `--scale` says, and the host shrinks it back to
your screen's size anyway. Start a headless one instead (`kwin_wayland
--virtual --no-lockscreen --width 1400 --height 800 ...`), set its scale
from inside with `kscreen-doctor output.1.scale.1.75`, and capture with
`org.kde.KWin.ScreenShot2.CaptureActiveScreen` and `native-resolution`
set: Spectacle's captures come out at the logical size. KWin answers only
programs that a `.desktop` file with
`X-KDE-DBUS-Restricted-Interfaces=org.kde.KWin.ScreenShot2` names; put
that file under the nested session's own `XDG_DATA_HOME`.

`./install.sh decoration` builds the plugin, installs it into Qt's plugin
directory (one password prompt) and selects it; the decoration in use
before is kept in `~/.local/share/windows-modern/backup/kwin-decoration`.
`./uninstall.sh decoration` selects it again and removes the plugin.

## Not done yet

- The plugin has no settings page.
