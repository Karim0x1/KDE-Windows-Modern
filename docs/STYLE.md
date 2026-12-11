# Windows Modern — Style Specification

This document describes the visual style, color palette, and layout
decisions for the Windows Modern KDE Plasma theme. It serves as a
reference for maintaining consistency across all components.

---

## Design Philosophy

The theme targets an authentic **Windows 11** look on KDE Plasma 6.
Two variants are provided:

- **Dark** (`Windows-modern-dark`) — Win11 dark mode
- **Light** (`Windows-modern-light`) — Win11 light mode

Each variant ships matching assets for the plasma desktop theme,
aurorae window decoration, Kvantum Qt style, color scheme, and
look-and-feel package.

---

## Color Palette

### Dark variant

| Token | Hex | Usage |
|---|---|---|
| Window/panel background | `#202020` | |
| Panel background (opaque) | `#101010` | Taskbar / panel fill when solid (Windows 10's dark taskbar) |
| Acrylic/popup background | `#2C2C2C` | Tooltips, flyouts, applet popups |
| Surface border (active) | `#3F3F3F` | Window borders, popup borders |
| Surface border (inactive) | `#2A2A2A` | Inactive window borders |
| Text (primary) | `#FFFFFF` | Title bar text, popup text, icons |
| Text (inactive) | `30,30,30 @ 50%` | Inactive title bar text |
| Highlight/accent | `#0078D7` | Focus indicators, links, selection, controls (Windows 10's accent, the same in both modes) |
| Button hover bg | `#3F3F3F` | Hover states |
| Button bg | `#2C2C2C` | Button backgrounds |
| Close hover | `#C42B1C` | Close button hover (Win11 red) |
| Close pressed | `#9E1B1B` | Close button pressed (Win11 dark red) |

### Light variant

| Token | Hex | Usage |
|---|---|---|
| Window/panel background | `#F9F9F9` | |
| Acrylic/popup background | `#F9F9F9` | Tooltips, flyouts, applet popups |
| View background | `#FFFFFF` | List views, input fields |
| Surface border (active) | `#E5E5E5` | Window borders, popup borders |
| Surface border (inactive) | `#D5D5D5` | Inactive window borders |
| Text (primary) | `#1E1E1E` | Title bar text, popup text, icons |
| Text (inactive) | `153,153,153` | Inactive title bar text |
| Highlight/accent | `#0078D7` | Focus indicators, links, selection, controls (Windows 10's accent, the same in both modes) |
| Button hover bg | `#E9E9E9` | Hover states |
| Button bg | `#F3F3F3` | Button backgrounds |
| Close hover | `#C42B1C` | Close button hover (Win11 red) |
| Close pressed | `#9E1B1B` | Close button pressed (Win11 dark red) |

> Color values are sourced from the WinUI 3 (microsoft-ui-xaml)
> theme resource dictionaries.

---

## Components

### Plasma Desktop Theme

Location: `plasma/desktoptheme/Windows-modern-{dark,light}/`

Based on the Win11OS-dark plasma theme by yeyushengfan258, with all
`.svgz` files expanded to `.svg` and the following modifications:

#### Panel background (`widgets/panel-background.svg`)

- **Dark fill `#1C1C1C`** when opaque (Win11 taskbar color); dialog
  and popup backgrounds (`background.svg`) remain `#2C2C2C`.
- **No shadow** — all `shadow-*` elements set to `opacity:0`,
  `shadow-hint-*-margin` rects zeroed (width/height = 0).
- **48px panel height** supported (Win11 taskbar height) — the SVG
  hint margins scale cleanly to the taller panel; the original
  30px is also still usable.
- Three variants maintained: `widgets/`, `solid/widgets/`,
  `translucent/widgets/`.
- Light variant uses reduced border opacity (0.08 vs 0.3) for
  visibility on light backgrounds.

#### Panel layout template (`plasma/layout-templates/org.kde.windowsmodern.panel/`)

A Plasma 6 layout-template package that builds a Windows 10-style taskbar
when selected from **Add Panels** in the desktop context menu, or
applied via `kpackagetool6`. Installed to
`~/.local/share/plasma/layout-templates/` (or `/usr/share/` as root)
by `install.sh`.

The `contents/layout.js` creates:

- Bottom panel, 40px tall (the Windows 10 taskbar at 100% scale;
  resizable after adding), `lengthMode=fill`, no auto-hide.
- Panel docked to screen edge (`floating=false`). "Applets Only"
  floating (applets inset, panel docked) cannot be set from a layout
  script — the `floatingApplets` PanelView property is not exposed in
  the Plasma scripting API, and writing it via `ConfigFile` doesn't
  work because plasmashell holds config in memory. Users must toggle
  "Floating → Applets Only" manually in Panel Settings after adding.
- Opaque background (`panel.opacity="opaque"`) — no adaptive
  translucency toggling when windows touch the panel.
- Widgets left→right:
  1. *(No left spacer: Windows 10's taskbar starts at the left edge.)*
  2. **Start** — `org.kde.windowsmodern.startmenu` (falls back to
     `org.kde.plasma.kickoff`; icon `start-here`). A custom Windows-logo
     icon is provided, with both a scalable version and a fixed
     `48/apps/start-here.svg` that draws the logo at 30px so it matches
     the app-icon size on a 48px panel.
  3. **Icon-only task manager** — `org.kde.plasma.icontasks` (grouped
     by app, immediately right of Start). Pinned: the browser, the file
     manager, Discover (Windows 10's Edge, File Explorer, Store).
  4. **Right expanding spacer** — `org.kde.plasma.panelspacer`. Keeps
     the system tray on the far right.
  5. **System tray** — `org.kde.windowsmodern.systemtray`. The overflow
     chevron (`^`) sits left of the tray icons, as on Windows 10 (the
     "Direction" setting mirrors the whole tray).
     The tray always ends with input language, network, volume, battery,
     in that order, as on Windows 11 (`s_windowsTail` in
     `windowstray.h`; checked by `tests/panel/e2e.py tray-order`).
     Network, volume and a laptop's battery are always shown. Every other
     item follows Plasma's settings: "Show when relevant" puts it in the
     tray while it is active and behind the chevron while passive, "Show
     only in popup" keeps it behind the chevron (`calculateEffectiveStatus`
     in `systemtraymodel.cpp`). Bluetooth, Brightness & Color, Weather,
     Vaults and the video bridge are not behind the chevron while passive.
  6. **Digital clock** — `org.kde.windowsmodern.digitalclock` (with a
      fallback to `org.kde.plasma.digitalclock`). Windows 10's taskbar
      clock: the time over the date, no seconds by default,
      `use24hFormat=1` so it follows the user's locale. Clicking it opens
      Windows 10's flat clock and calendar flyout (see below).
  7. **Show Desktop** — `org.kde.windowsmodern.showdesktop`, Windows 10's
      5 px button at the end of the taskbar (see below). Click minimizes
      every window; click again restores them.

The template does not replace an existing panel automatically; users add it
via right-click desktop → Add Panels → "Windows Modern Panel".

In addition, each look-and-feel package ships the same layout as
`contents/layouts/org.kde.plasma.desktop-layout.js` (the file name
Plasma 6 expects for the default `org.kde.plasma.desktop` shell). When a
user applies the global theme in System Settings → Appearance → Global
Theme and chooses to use the desktop layout from the theme, Plasma
removes any existing panels and creates the Windows Modern Panel
automatically.

#### Show Desktop applet (`plasma/applets/org.kde.windowsmodern.showdesktop/`)

Windows 10's Show desktop button, measured in a Windows 10 VM at 100%.
A simplified fork of [Zren's plasma-applet-win7showdesktop](https://github.com/Zren/plasma-applet-win7showdesktop)
(itself a fork of KDE's `org.kde.plasma.showdesktop`).

- **Look** — 5 px wide, the taskbar's full height: a 1 px line on its
  left (`#707070` on the dark `#101010` taskbar, `#BEBEBE` on the light
  `#EEEEEE` one: white at 40% / black at 20%), and the 4 px beside it lit
  while hovered, pressed or focused (`#272727` / `#F5F5F5`: white at
  9.8% / 41%); the line does not change. No icon (only in edit mode), no
  tooltip, no peek.
- **Screen edge** — the panel leaves a margin (7 px here) after its last
  applet. The button is still the screen's last 5 px: the applet
  measures the distance to the panel window's end, takes only what the
  margin does not cover (at least 1 px) and draws the line and the lit
  area into the margin. Plasma delivers no pointer events past an
  applet's bounds, but the panel moves events from its margin onto the
  nearest applet, so the click area covers the applet itself and the
  screen's last pixel, the pointer pushed into the corner included, hits
  the button.
- **Behaviour (Windows 10's, checked in the VM)** —
  `MinimizeAllController.qml` minimizes every window of the current
  desktop and activity, on every screen, and remembers them; the next
  click restores exactly those, least recently used first, then gives
  focus back to the window that had it. Once any window is back on
  screen (restored from the taskbar, or a new one), the next click
  minimizes again and only what it minimized comes back. The state is
  read from the windows themselves when clicked, not tracked from focus
  changes: an earlier controller reset itself when KWin focused the next
  window while they were being minimized, so its second click restored
  nothing.
- **Not KWin's show-desktop mode** (`KWindowSystem.showingDesktop`,
  Plasma's own Show Desktop): there windows are only hidden and
  activating any one brings them all back, like Windows' "Peek at
  desktop", which is not what this button does.
- Hovering a drag over the button shows the desktop (250 ms), so the
  drag can be dropped there.

Config key (`contents/config/main.xml`): `size` (int, default 5, the
button's width). Installed to `~/.local/share/plasma/plasmoids/` (or
`/usr/share/plasma/plasmoids/` as root) by `install.sh`.

#### Search and Task View buttons (`org.kde.windowsmodern.search`, `org.kde.windowsmodern.taskview`)

Optional pure-QML applets for Windows 11's taskbar search box and Task
View button. They are **not** in the panel layout; users add them from
Add Widgets. The icon buttons are `TaskbarButton.qml` and their glyphs
`Glyph.qml`, which both packages carry as identical copies
(`verify-all.sh` checks); the search box is `SearchBox.qml`.

- **Search box** (Search's default; `searchMode` 0) — a 220 × 32 pill in
  a 48 px taskbar, scaled with the panel's thickness, 4 px from its
  neighbours. Width: the stock box's (Windhawk taskbar themes select it
  as `SearchButtonRootGrid[Width=220]`); height: the 32 px those themes
  give the matching search background (2026 Insider builds add 4 px).
  Fully rounded ends. Glyph 16 px, 12 px in; placeholder "Search" 8 px
  after it in WinUI TextFillColorSecondary. Fill ControlFillColorDefault
  (dark `#0FFFFFFF`, light `#B3FFFFFF`), hover ControlFillColorSecondary
  (`#15FFFFFF` / `#80F9F9F9`), pressed ControlFillColorTertiary
  (`#08FFFFFF` / `#4DF9F9F9`), 1 px ControlStrokeColorDefault border
  (`#12FFFFFF` / `#0F000000`).
- **Search icon only** (`searchMode` 1, and always on vertical panels)
  and **Task View** — square cells: as wide as a horizontal panel is
  thick, as tall as a vertical panel is wide.
- **Hover** — the Icon Tasks hover tile, pixel for pixel: tasks.svg's
  `hover` frame has 2 px transparent borders around `hover-center`, a
  26 × 26 tile (rx 4, 1 px stroke) that KSvg stretches, stroke included
  (27 × 27 bounds), over the rest of the cell. In a 48 px cell that is a
  44 × 44 tile inset 2 px with ~6.5 px corners; fill 6 % white (dark) /
  3.5 % black (light), stroke 3 %. The button renders that same rect with
  Qt's SVG renderer, at device pixels, so it matches the theme's frame
  exactly. The frame itself can't be used: `hover-center` also holds
  the running-app indicator bar.
- **Pressed** — the same tile with WinUI's pressed fill
  (SubtleFillColorTertiary, `#0AFFFFFF` / `#06000000`) and the glyph
  scaled to 90 %.
- **Glyphs** — the applets' own 24 × 24 drawings (a magnifier with its
  handle down-left, as Windows draws it; two overlapping rounded squares,
  the back one at 40 %), in the colour scheme's text colour, sized by
  Icon Tasks' rule: the cell minus 4 px rounded down to a standard icon
  size, 32 px in a 48 px taskbar. They fill ~20 of 24 units, so they
  look as large as the app icons' art (~28 px). Theme icons can't do
  this: the Windows Modern pack has full-colour icons under the
  monochrome glyphs' names (and their `-symbolic` fallbacks) from 32 px
  up.
- **Search** calls `org.kde.PlasmaShell.activateLauncherMenu` (what the
  Meta key does): the Start menu opens with its search field focused.
- **Task View** invokes the `kwin` global shortcut action `Overview`
  (Win+Tab) through `org.kde.kglobalaccel`.

#### Start Menu applet (`plasma/applets/org.kde.windowsmodern.startmenu/`)

Karim's W10 launcher (`fr.karim.launch`, kept apart in
`plasma/applets/w10-launcher/`), under Windows Modern's ID and drawn as
Windows 10's Start, measured in a Windows 10 VM at 100% (dark and light,
transparency effects off). **Only its look changed**: what it does — Kicker's
models, the applications list and its recent additions, the KRunner search
and its queued Return, the favourites' drag and drop and right-click menu, the
settings — is the launcher's own, and so are the applications list's and the
search's looks. `plasma/applets/w10-launcher/docs/upstream.md` says which
of its mechanisms come from Kickoff.

- **Surface:** the popup's theme frame and Plasma's line against the panel
  are hidden and the theme's `start-menu` surface (`#1F1F1F` dark,
  `#E4E4E4` light) fills the whole window, flat and square, with no frame
  against the taskbar or the screen's edges (`removeBorderStrategy`). It
  follows the panel's opacity, as every popup of a panel applet does.
  640 px tall; the width is the launcher's (rail, list, tiles).
- **Start button** (`CompactRepresentation.qml`): the screen's first
  48 px along the taskbar, drawn into the panel's start margin (as Show
  Desktop at the end), and its full thickness (`CanFillArea`). The
  `icon` setting (`start-here`: Windows 10's logo in our icon theme, its
  16 px pixels as Windows draws them) at 16 px on whole pixels, in the
  panel's text colour. Measured in the VM 2026-12-06: hovered, the whole
  button is lit (white 9.6%, also with Start open) and the logo turns the
  accent's light shade (26% white: `#429CE3` for `#0078D7`); held, lit
  6.3% and the logo the accent, not shrunk. Start open keeps it lit,
  without Plasma's blue line over an open applet
  (hidden as the clock hides it).
  At other scales than 100% (`StartLogo.qml`) the logo is drawn from its
  shape in device pixels: 16 px rounded (28 device px at 175%), four
  panes whose gaps (column 6 and row 7, 1 px at 100%, 2 px at 175%) are
  whole device pixels on whole device pixels, only the slanted top and
  bottom edges antialiased; the button puts it on a whole device pixel.
  The window's own scale is `Window.window.devicePixelRatio`:
  `Screen.devicePixelRatio` is the output's integer scale (2 at 175%).
- **Rail** (`SideBar.qml`): 48 px flush with the left edge; flat 48 px
  buttons, 16 px glyphs (icon theme, see Glyphs) centred 25 px in, lit white over the menu while hovered (`#353535` /
  `#F4F4F4`: white 9.8% / 59%) and while pressed (`#4C4C4C` / `#EFEFEF`:
  white 20% / 41%, so lighter than hovered in dark mode and darker in
  light), measured 2026-12-06 in both modes, as are the power menu's and
  the open rail's. The menu button at the top; at the bottom the launcher's
  shortcuts in Windows 10's order: the account (its picture in a 20 px
  circle, else a grey head; opens Users), Downloads, Home, Settings,
  Power (Suspend, Shut Down, Restart). Each shortcut but Power can be
  hidden (Sidebar buttons settings). The power menu is Windows 10's, in the
  launcher's window 4 px above the button from the menu's left edge: 258 px,
  1 px border (`#1C1C1C` / `#C5C5C5`) on `start-popup` (`#2B2B2B` /
  `#E4E4E4`), 4 px above and below 32 px rows, glyph (moon, power,
  restart) centred 22 px in, 12 px text 42 px in, the hovered row lit
  (`#404040` / `#F4F4F4`), the pressed one `#555555` / `#EFEFEF` and
  shrunk to 97% around its centre, as Windows 10 presses it; an action the session does not offer is dimmed.
  Resting the pointer on it for 600 ms,
  or the menu button, opens it over the list: 256 px of `start-pane`
  (`#2C2C2C` / `#E9E9E9`), "START" in bold 15 px, each button named in
  15 px 50 px in (the account by the user's name), the hovered row
  `#414141` / `#F6F6F6` (pressed `#565656` / `#F2F2F2`), a 12 px shadow on the list (22% black at its
  edge). It closes when the pointer leaves, a button is used, or the
  launcher closes. No tooltips: the open rail names the buttons.
- **Glyphs** (`win10/Glyph.qml`): monochrome icons of the icon theme,
  asked for by standard names (`application-menu-symbolic`,
  `folder-download-symbolic`, `system-file-manager-symbolic`,
  `preferences-system-symbolic`, `system-shutdown-symbolic`,
  `system-suspend-symbolic`, `system-reboot-symbolic`, `user-symbolic`)
  and drawn in the menu's text colour. The windows-modern icon theme
  carries Windows 10's own (Segoe MDL2 Assets) under those names, made by
  `scripts/theme/mdl2-icons.py DIR` from SVGs exported from a Windows copy;
  so every app asking for those names gets them too (the same script
  gives the tray, media, arrow and pin names Windows 10's glyphs; see its
  table). A font glyph fills its
  em; the generator pads it to KDE's margin (16 px of a 22 px icon, as
  Breeze), so they match other icons, and the menu draws them as 22 px
  icons to get Windows' 16 px glyph. Another icon theme gives its own
  glyphs. `verify-all.sh` checks that each name the
  menu uses is in the theme.
- **Tiles** (`FavoriteList.qml`): the favourites on a grid of 52, 104 or
  208 px cells (the Favorite tiles setting): Windows 10's small (48 × 48),
  medium (100 × 100) and large (204 × 204) tiles, 4 px apart, six, three
  or two columns wide. White over the menu (`#353535` / `#EFEFEF`), a 2 px
  border inside while hovered (`#9A9A9A` / `#F7F7F7`), the accent while
  dragged or under a drop. Icon 24, 32 or 48 px, centred (a little above
  the middle when named); the name, 12 px, 8 px in with its baseline 8 px
  up, on medium and large tiles. No groups and no live tiles.

`tests/startmenu/tst_startmenu.qml` checks the rail's buttons, order,
toggles and opening, and the tiles' sizes, icons, names and columns. The
launcher's own harnesses (`plasma/applets/w10-launcher/tests/`) check its
behaviour; run against this package they differ from the original only in
the checks of the old rail and tile looks.

#### Digital Clock applet (`plasma/applets/org.kde.windowsmodern.digitalclock/`)

A pure-QML fork of the upstream `org.kde.plasma.digitalclock`, rebranded
as `org.kde.windowsmodern.digitalclock` and redrawn as Windows 10's clock,
measured in a Windows 10 VM at 100% in dark and light mode. It reuses
the Plasma clock and calendar backends (`org.kde.plasma.clock`,
`org.kde.plasma.private.digitalclock`) for time and date formats and
time zones.

**Text, clock and flyout**: native text, like the rest of Plasma
(`Text.NativeRendering`): FreeType rasterises each glyph at the screen's
own pixel size, with the smoothing and hinting set in System Settings >
Text & Fonts (sub-pixel colour or greyscale, slight or full hinting), and
each line sits on whole pixels. Nothing here overrides those settings.
Curve and distance-field rendering (`CurveRendering`, `QtRendering`) are
never snapped to pixels and look soft at these sizes: don't use them.
It is not Windows' text pixel for pixel: FreeType ignores Segoe UI's
horizontal hints, so some stems fall between two pixels, and Windows 10's
shell is greyscale where Fedora's KDE default is sub-pixel. Hinting: Full
in System Settings gives the crispest result.

**Taskbar clock** (`CompactRepresentation.qml`):

- Segoe UI (the system font's family) 12 px, regular; with the system's
  hinting, widths can differ from Windows' by a few pixels ("04/12/2026"
  is 58 px of ink there). Set by hand, the size
  defaults to 9 pt, Windows 10's. Lines are 19 px apart and centred on the
  taskbar's full height, not the applet's (the panel insets applets by
  its margins; `getMargins` of the applet container), so baselines fall
  on rows 15 and 34 of a 40 px taskbar. The text only shrinks when the
  taskbar is too thin for the lines' ink.
  The default date is the locale's short date with a four-digit year
  (`shortDateFullYear` in `code/dateformat.js`).
- 6 px either side of the widest line's ink (70 px for "04/12/2026").
- Lit while hovered and while the flyout is open, over the taskbar's
  full height: `#272727` on the dark taskbar, `#F5F5F5` on the light one
  (white at 9.8% / 41%). Plasma's own open-applet mark (the theme's
  active-tab frame, a blue line: the desktop shell's
  `CompactApplet.expandedFeedback`) is hidden for this applet.
- Hovering shows the long date as its tooltip.

**Flyout** (`ExpandedRepresentation.qml`, `CalendarView.qml`, colours in
`Win10Palette.qml`): 360 × 495 px, flat `#1F1F1F` / `#E4E4E4`, square,
against the taskbar, with a 1 px border on the sides away from the
taskbar and the screen's edge (left and top, corner included, outside
the 360 × 495): translucent grey, `#565656` at 50% in both modes, over
whatever is behind (measured over a black and a white desktop; the
theme's "flyout" frame, shared with the jump list: see Transparency
effects). Plasma's popup draws the theme's frame as an item
(`PlasmaQuick::DialogBackground`) in a transparent window: the flyout
hides it, so the border shows the desktop, and is put in the popup
window's `contentItem` over the whole window (KWin still draws the
theme's shadow). The popup is told to drop the frame on the sides
touching the taskbar and the screen (`removeBorderStrategy`). The shell
also puts a 1 px line between a panel and its popups (an `SvgItem`, and
that row added to the popup, `extraHeight`): hidden too, and taken off
our size, so the window is exactly 361 × 496 px, border included.
The flyout closes as Plasma's popups do, when another window takes
focus (an app, another applet's popup): unlike Windows 10, a click on an
empty part of the taskbar leaves it open. A pass-through mouse area over
the panel that closed it there stopped another applet's popup from
opening (it opened while ours was still closing, and lost focus), and
working around that took more code than the difference is worth.
Positions are the flyout's own, measured (text by its baseline and its
first pixel of ink):

| Element | Measured |
|---|---|
| Time with seconds | Segoe UI Light 46 px, tabular figures, x 24, baseline 60 |
| Long date (link: back to today) | 14 px, x 24, baseline 87, `#A6D8FF` / `#004275` |
| Line under the header | row 111, `#4C4C4C` / `#B6B6B6` |
| Month title (zooms out) | 15 px, x 24, baseline 144, `#DFDFDF` / `#212121`, base colour when hovered |
| Chevrons (page) | 16 × 9 px at x 268 and 316, rows 133-141, `#CDCDCD` / `#3A3A3A` |
| Day names | 12 px, two letters, baseline 182 |
| Days | 7 × 6 cells of 46 × 40 px, 2 px apart, from (13, 197); 15 px digits, baseline 24 px into the cell; other months `#797979` / `#898989` |
| Today | filled `#0078D7`, white semibold digits (a selected day stays regular); when also selected: 2 px ring, 2 px black / white gap, fill |
| Selected day | 2 px `#0078D7` ring |
| Hovered day or tile | 2 px ring, `#797979` / `#F4F4F4` |
| Year and decade | 4 × 4 tiles of 82 × 70 px, 2 px apart, from (13, 160); 15 px text, baseline 41 px into the tile; the current one filled, semibold |
| Date and time settings | 15 px link, x 24, baseline 477; opens System Settings' Date & Time page |

Links are the accent's shade, base at 60% when hovered and 40% pressed.
The accent is Windows 10's `#0078D7`, as in the colour schemes. The year view shows the year's 12 months and
the next year's first four (dimmed); the decade view (`2020 - 2029`)
shows 2018 to 2033, outside the decade dimmed. The title zooms out
month → year → decade; picking a tile zooms back in. The chevrons, Page
Up/Down and the wheel page by month, year or decade (a page per wheel
notch, 120 units of `angleDelta`: a touchpad's small deltas are added
up), and the grid
slides as on Windows 10, like a list scrolled by whole rows: the next
page comes up from below (the previous one down from above) in 300 ms
while the title and day names stay; a month scrolls by the weeks between
the two grids, a year by three rows of months, a decade by a whole page.
Pages are opaque, so the rows two pages share do not show twice. The
flyout always opens on this month, at once: the calendar goes back to
today without sliding as the flyout closes (and again as it opens). The
arrow keys move
the selected day, Home goes back to today; the flyout always opens on
today's month. Additional clocks (Time Zones settings) are listed under
the date, 20 px a row, and push the rest down.

Left out: Windows 10's agenda (later Windows 10 versions show "Configure
agenda" at the bottom; early ones had the settings link that is there
instead), calendar events, week numbers, and the popup width setting.

Config keys are upstream's but `showWeekNumbers`,
`enabledCalendarPlugins` and the former `expandedWidth`. Build and
install with `./install.sh digitalclock`.

#### System Tray applet (`plasma/applets/org.kde.windowsmodern.systemtray/`)

A C++ fork of the upstream Plasma system tray, rebranded as
`org.kde.windowsmodern.systemtray`; its taskbar buttons and chevron
flyout are Windows 10's, its applet pages still Windows 11's.
It is a full `Plasma::Containment`, so child applets (network, volume,
battery, clipboard, notifications, etc.) appear and disappear
automatically. The QML UI is embedded in the compiled `.so`; a separate
KPackage must not be installed (it causes the dark-rectangle popup bug).
See `docs/SYSTEMTRAY_ARCHITECTURE.md` and
`plasma/applets/org.kde.windowsmodern.systemtray/BUILD.md`.

Tray icons stay separate, Windows 10 style: each opens its own page
(network, volume, battery…). Measured against Windows 10 at 100% on the
40 px taskbar:

- **Buttons** (`AbstractItem.qml`, sizes in `main.qml`): 22 px icons on
  22 px buttons, 2 px apart (24 px per icon: `iconSpacing` 2 px).
  Windows' glyphs fill 16 px; the icon theme's status icons are 22 px
  drawings with a margin, so they are shown at their own 22 px (sharp,
  about 16 px of ink) rather than shrunk to 16 (12 px of ink). A button is lit over the taskbar's
  whole height (the panel's insets, from the applet container) while
  hovered and while its flyout is open, in the clock's colour:
  `#272727` on `#101010` dark, `#F5F5F5` on `#EEEEEE` light. Plasma's
  active-tab mark under an open applet is gone. One row of icons per
  40 px of taskbar.
- **Chevron** (`ExpanderArrow.qml`): a 24 px button 1 px from the first
  icon, with a 12 × 7 px chevron in a 1 px antialiased line (ink in
  columns 6–17 and rows 16–22 of the button), white or black, pointing
  away from the taskbar. Lit only while hovered: opening the flyout
  changes neither the button nor the glyph. Tooltip "Show hidden icons".
  Left of the icons (the "Direction" setting, `reverseIconOrder`,
  mirrors the whole tray).
- **Closing:** as Plasma's popups, when another window takes focus; a
  click on an empty part of the taskbar leaves them open (see the clock
  flyout).
- **Tooltips:** on, as on Windows; Plasma's own setting turns them off
  (System Settings > General Behavior > "Show informational tooltips").
- **Hidden icons** (`HiddenItemsView.qml` in `OverflowWindow.qml`, its
  own popup window sized by the grid: the applet popup sizes its window
  from the content plus a frame padding that changes while Plasma places
  it): Windows 10's overflow, a
  flat square centred on the chevron and touching the taskbar, no
  shadow, title or padding (the theme's frame is hidden, and its
  `borders` are cleared each time Plasma places the window: Plasma draws
  a popup's shadow only along the edges its frame keeps). The tray
  flyouts' 1 px border ("flyout", `#565656` at 50%) on every side but
  the taskbar's, drawn by the grid itself. 40 px cells, icons centred (22 px, as on the taskbar; Windows'
  16 px glyphs have no margin), filled left to right and top
  to bottom; as many columns as the square root of the count, rounded up
  (measured: three icons 2 × 2, 80 × 80 px; five icons 3 × 2,
  120 × 80 px). `#282828` dark, `#E4E4E4` light; a
  hovered (or keyboard-chosen) cell is lit 1 px inside it, `#3D3D3D` /
  `#EFEFEF`. No names: the tooltip names each icon. Clicking one opens its
  page or the app, as from the taskbar. Between the grid and a page (and
  back), the window being left stays open until the other has the focus
  (`handOver` in `main.qml`): closed first, the focus went elsewhere and
  the other closed for losing it.

The Quick Settings toggles and sliders (`ActionPanel.qml`, `lib/`,
`components/`) are no longer shown: Windows 10 has them in the Action
Center, which is not ported yet.

#### Icon Tasks applet (`plasma/applets/org.kde.windowsmodern.icontasks/`)

A C++ fork of the upstream `org.kde.plasma.taskmanager` (from
plasma-desktop), restyled as the Windows 10 taskbar. The C++ backend is preserved
unchanged (jump lists, places, recent docs, app categories, smart
launcher badges, audio stream matching). The QML UI is forked from
upstream with small Windows 10 changes:

- **Always icons-only** — `iconsOnly` hardcoded to `true`.
- **Button and icon size** — tiles are 1.2 × the taskbar's height wide,
  1 px apart, and icons 0.6 × down to a size icon themes draw (16, 22,
  24, 32, 48…: any other size is a blurry scaled copy): 48 × 40 px tiles
  on a 49 px pitch and 24 px icons on a 40 px taskbar, measured on
  Windows 10 at 100%, and 24 px up to a 53 px taskbar;
  `LayoutMetrics.js` (`tileGap`, `taskIconSize`; Task.qml keeps the tile
  off the button's last pixel and centres the icon on the tile, on whole
  pixels).
- **Running bar** — `TaskIndicator.qml` (local file, not upstream): 2 px
  along the panel's screen edge; inset by 1/12 of the button at each end
  while the app is in the background, full width when it is active or
  hovered, animated between the two. An app with several windows looks
  like a stack: with the bar full, the last 1/16 of the tile (3 px) is
  the back button behind a 1 px seam; with the bar inset 4 px, the seam
  is 35 px into a 48 px tile (an 8 px back segment on the bar; measured
  on Windows 10 for an active and a background app). Seam and back
  are shaded on the lit tile and on the bar by their own elements.
  Colours come from `widgets/tasks.svg` (below).
- **Hidden subtext in thumbnail mode** — desktop/activity info ("On
  Desktop 2") is hidden when a window thumbnail is visible (Win11
  behavior — it's noise when the preview already shows the window).
- **Close button** — replaces the upstream `PlasmaComponents3.ToolButton`
  with a 32 px square flush in the lit card's top-right corner, shown on
  card hover, with a thin 12 px cross. It sits in the popup's
  `contentItem` above the cards, not in the title row: part of it lies in
  the popup's frame margin, where a layout's children get no pointer
  events.
  Transparent by default, `#E81123` at 80% under the pointer (`#C61A28`
  on a dark card, `#E93D4B` on a light one), `#F1707A` pressed.
- **Preview cards** (measured on Windows 10 at 100%) — thumbnails up to
  192 × 108 px, shaped like the window's picture (its stream size, once
  it plays); the title is centred in the card's top 32 px (icon at
  8 px, text at 32 px), the thumbnail starts 1 px below that band (33 px
  from the card's top), with 8 px to the card's other edges. The popup
  is Windows 10's own grey and has no border: `#282828` dark, `#E4E4E4`
  light, or with transparency effects `#323232` at 80% / `#E3E3E3` at
  85.5% (the theme's "preview-popup", see Transparency effects). Cards are lit with white: hovered 10% dark / 19% light (×1.6
  pressed), the active window's card half that even when not hovered (no
  bold title), right up to the popup's edge; cards are 1 px apart. The
  whole card is clickable (left: activate, middle: close, right: menu),
  not just its thumbnail. The popup sits on the taskbar with no frame or
  shadow on that side (`setRemoveBorderStrategy` in
  `floatingtooltipdialog.cpp`). A group's cards sit in a plain
  `ListView` that clips, scrolls and shows a scroll bar only when the
  windows do not fit on the screen (decided from the content, never from
  geometry). Checked live by `tests/icontasks/e2e.py win10`.
- **Buttons that never move** — while the panel has room for every
  button at full size, that width is the applet's minimum
  (`panelRoomForTasks` in `main.qml`). Plasma's expanding spacer sizes
  itself from the containment's whole width while applets are laid out
  inside the panel's margins, so the row asks for a few pixels more than
  there are, and Qt shrinks every applet that can shrink in proportion.
  The task list lost a fraction of a pixel that depended on the number
  of buttons: rounded, one button came out 1 px narrower and the icons
  after it moved each time a task opened or closed (6 tasks, not 5).
  Now the spacer absorbs the shortfall; on a crowded panel the buttons
  shrink as upstream.
- **Right-click menu = Windows 10's jump list** (`JumpListWindow.qml`,
  built by `ContextMenu.qml`; measured on Windows 10 at 100%, its
  transparency effects off) — a QML popup instead of a Qt menu, with
  every entry of Plasma's menu. 256 px wide, centred on the button and
  kept on screen, flat against the taskbar, with the clock flyout's 1 px
  translucent border (the theme's "flyout" frame, `#565656` at 50%) on
  the sides away from the
  taskbar and the screen's edges (the theme's frame item is hidden; KWin
  still draws its shadow). Two sections, each padded 7 px top and
  bottom:

  | | Dark | Light |
  |---|---|---|
  | List section (places, recent files, the app's actions) | `#1F1F1F`, hover `#353535` | `#D5D5D5`, hover `#EEEEEE` |
  | Tasks section | `#101010`, hover `#272727` | `#E4E4E4`, hover `#F4F4F4` |
  | Text / headers | `#FFFFFF` / `#A5A5A5` | `#000000` / `#555555` |

  Rows 32 px: a 22 px icon at x 13 (glyphs such as close or pin in the
  text colour), the system font at 14 px from x 50 on a baseline 21 px
  down (a little larger than Windows 10's 16 px icons and 12 px text,
  by choice: `iconSize` and `fontSize` in `JumpListWindow.qml`); headers 30 px tall, text from x 13, baseline 22. A hovered (or
  keyboard-chosen) row is lit 1 px inside its slot (254 × 30); a pressed
  one is lit white 20% / 41% (list `#4C4C4C` / `#E6E6E6`, tasks
  `#404040` / `#EFEFEF`: lighter than hovered in dark mode, darker in
  light) and shrunk to 248 px wide around its centre, measured
  2026-12-06. The
  tasks section ends as on Windows 10 with the app (starts it when only
  pinned, another window when running), pin / unpin and close; Plasma's
  entries go above them: media controls, More (window actions,
  grouping, the applet's and the panel's settings), Move to Desktop,
  Show in Activities (More and Move to Desktop can be hidden: Behavior
  settings, "Right-click menu"). Each places group (Remote, Recent…) is a heading
  of its own, like Windows' Pinned and Frequent (`Backend::
  subMenuActions`). Submenus open to the side in the list style,
  overlapping the menu by 1 px (`margin: -1`) so their borders lie on
  the same pixel: one line, not two translucent ones side by side (at
  −2 the submenu covered a pixel of the menu's content), and
  leave keyboard focus with the menu (Up/Down, Return, Right/Left, Esc).
  A checked row shows a check mark in the icon's place; text always
  starts at x 42, icon or not. An app action without an icon of its own
  (a `.desktop` action) shows the app's, as Windows does for a task that
  has none (`Backend::jumpListActions`). Separators are dropped. Like the
  clock flyout, it closes when another window takes focus (see there).
  Being QML, it also works under uinput
  input, unlike the native menu it replaces.

No font is forced — the global `Kirigami.Theme.defaultFont` is used
throughout, matching the rest of the desktop.

The QML UI is embedded in the compiled `.so`; a separate KPackage must
not be installed. Build and install with `./dev.sh` or
`./install.sh icontasks`. See
`plasma/applets/org.kde.windowsmodern.icontasks/BUILD.md`.

The fork registers under the stock plugin ID `org.kde.plasma.icontasks`
(the source directory is still `org.kde.windowsmodern.icontasks/`). The
panel layout template and look-and-feel layout scripts therefore add
`org.kde.plasma.icontasks`, which loads the fork when it is installed and the
stock icons-only task manager otherwise. Because that ID belongs to a
distro-owned package, `dev.sh` moves the stock KPackage aside to
`/var/lib/windows-modern/backup/` and `uninstall.sh` restores it.

#### Transparency effects (`scripts/theme/transparency.py`)

Windows 10 has one switch (Settings › Personalization › Colors). Ours is
the **panel's opacity** (Panel Settings › Opacity), as for Plasma's own
applets: set to Opaque (or Adaptive with a window touching the panel)
Plasma sets `ContainmentPrefersOpaqueBackground` and the panel and its
applets' popups use the theme's `solid/` files; otherwise, while KWin's
**Blur** effect is on, libplasma loads the theme's `translucent/` files
and KWin blurs behind them (Blur off: the plain, opaque files;
`./install.sh transparency off` turns Blur off). Every Windows Modern
popup follows it, including the clock flyout, the jump list and the
hidden icons' grid, which Windows 10 keeps opaque: each reads the hint
and draws its surface from `solid/widgets/windowsmodern-surfaces` or
`widgets/windowsmodern-surfaces`; our Start menu's "Follow the panel"
(the default) picks the solid frame the same way. Hovered rows and cells
are white over the surface (the share that gives Windows 10's hover
colour over the opaque one), so they stay see-through. The calendar's
old page is clipped to the rows the new one does not cover while they
slide (an opaque fill hid them before). Every value is in the theme,
written by `scripts/theme/transparency.py` (`verify-all.sh` fails on a
hand edit), never in an applet:

- `widgets/panel-background.svg` (Blur off) is the opaque taskbar, a copy
  of `solid/` (the panel set to Opaque); `translucent/` is the same
  shape in Windows 10's tint. Our panel layouts set the panel to
  **Translucent**, so it follows Blur; "Adaptive" would turn it opaque
  whenever a window touches it, which Windows 10's taskbar never does.
- The jump list and the clock flyout ask for the theme's solid popup
  frame (`backgroundHints` SolidBackground) for its mask: Plasma hands a
  popup frame's mask to KWin as the region to blur, and the other frames'
  masks keep Windows 11's rounded corners, so the square 1 px border
  showed the desktop blurred along its edges but sharp in its corners.
  `solid/dialogs/background.svg`'s mask is square (its visible frame is
  unchanged). KWin still blurs behind them. The hidden icons' grid (no
  shadow; its border drawn on every side but the taskbar's) and the tray's applet flyouts (network, volume…) do
  the same: Windows 10's
  network and volume flyouts are the clock flyout's surface, and the
  theme's popup frame (`translucent/dialogs/background.svg`, kept for
  Plasma's own popups such as Kickoff) has a lighter centre at 60%, which
  took on the colour behind it; the tray flyouts draw "tray-flyout" and
  the 1 px "flyout" border on the edges the popup keeps (`borders`). Their frame is hidden; the surfaces below are their
  background.
- `widgets/windowsmodern-surfaces.svg` holds Windows Modern's own
  surfaces, drawn with `KSvg.SvgItem` / `FrameSvgItem`: "preview-popup"
  (Icon Tasks' preview popup), "hidden-icons", "clock-flyout",
  "tray-flyout",
  "jump-list" and "jump-list-tasks", and the 1 px "flyout" frame (the
  jump list's and the clock flyout's border); `solid/` holds a copy of
  the opaque file.

Measured in the Windows 10 VM at 100%, transparency on, over a solid
black and a solid white desktop (a surface reading B and W is its tint at
opacity a = 1 − (W − B) / 255, tint = B / a):

| Surface | Dark | Light |
|---|---|---|
| Taskbar | `#000000` at 85.5% (opaque `#101010`) | `#EEEEEE` at 85.5% |
| Preview popup | `#323232` at 80% (opaque `#282828`) | `#E3E3E3` at 85.5% (opaque `#E4E4E4`) |

Windows 10 keeps the clock flyout, jump list and hidden icons opaque, so
their translucent values are not measured: the preview popup's opacity,
with the tint that gives their opaque colour over a black desktop (dark)
or a white one (light); the hidden icons take the preview popup's values
(same opaque grey).

| Surface | Dark (opaque) | Light (opaque) |
|---|---|---|
| Hidden icons | `#323232` at 80% (`#282828`) | `#E3E3E3` at 85.5% (`#E4E4E4`) |
| Clock flyout, tray flyouts | `#272727` at 80% (`#1F1F1F`) | `#DFDFDF` at 85.5% (`#E4E4E4`) |
| Jump list | `#272727` at 80% (`#1F1F1F`) | `#CECECE` at 85.5% (`#D5D5D5`) |
| Jump list tasks | `#141414` at 80% (`#101010`) | `#DFDFDF` at 85.5% (`#E4E4E4`) |
| Jump list, clock flyout | opaque | opaque |
| Their border | `#565656` at 50% | `#565656` at 50% |

Lit taskbar tiles, hovered cards, the clock's and Show desktop's hover
are white laid over the surface, so they need no translucent variant.
KWin's blur brightens what shows through a little (its contrast pass),
so translucent pixels over a busy desktop read a few levels lighter than
the plain mix. Windows 10's acrylic grain (Start, Action Center) is not
used by any surface ported so far.

#### Popups / tooltips

The following files were rewritten as clean 9-patch SVGs with
authentic Win11 colors (replacing the original hardcoded light
color schemes that caused unreadable white popups on dark theme):

| File | Purpose | Corners | Margin hints |
|---|---|---|---|
| `widgets/tooltip.svg` | Hover tooltips | 8px radius, 1px Fluent stroke | 8px |
| `dialogs/background.svg` | Dialog/popup backgrounds | 7px | 8px |
| `widgets/background.svg` | Applet/widget backgrounds | 7px | 8px |
| `widgets/translucentbackground.svg` | Translucent applet popups | 7px | 8px |

All four exist in both `widgets/`, `solid/widgets/`, and
`translucent/widgets/` as needed, with consistent colors.

Tooltips use a **subtle 1 px Fluent stroke** baked into the 9-patch
edge/corner tiles (dark: white `#14FFFFFF`, light: black `#14000000`)
to avoid the double-border artifact caused by an SVG `stroke`
against the tooltip window edge. The fill matches the acrylic/popup
spec for the default and translucent variants (`#2C2C2C` dark,
`#F9F9F9` light) while solid fallbacks keep `#323130` dark and use
`#F0F0F0` light. The soft outer drop shadow is 8px deep (matching the
8px corner radius so the shadow curves around the rounded body rather
than forming a square frame) at 0.16 dark / 0.14 light opacity for a
Win11 elevation penumbra.

#### Slider (`widgets/slider.svg` + Kvantum)

System-wide slider styling across Plasma applets and Kvantum (Qt apps).
The system tray flyout uses the default `PlasmaComponents3.Slider`, which
inherits the themed look.

| Element | Dark | Light |
|---|---|---|
| Filled track | `ColorScheme-Highlight` = `#0078D7` | `ColorScheme-Highlight` = `#0078D7` |
| Unfilled track | `ColorScheme-Text` @ 25% opacity (medium grey) | `ColorScheme-Text` @ 25% opacity (medium-dark grey) |
| Knob outer ring | `ColorScheme-Background` (dark grey) | `ColorScheme-Background` (white) with `#D5D5D5` border |
| Knob inner circle | `ColorScheme-Highlight` (cyan) | `ColorScheme-Highlight` (royal blue) |
| Hover/focus glow | `ColorScheme-Highlight` @ 20-30% opacity | `ColorScheme-Highlight` @ 20-30% opacity |

- **Kvantum** — `slider_width=4`, `slider_handle_width=16`. The
  `slidercursor-*` SVG elements render the two-circle knob (outer ring
  + inner accent). Groove elements use solid fills (`slider-normal-*`
  for unfilled, `slider-toggled-*` for filled).
- **Plasma theme** — `widgets/slider.svg` uses the same two-circle
  knob design. Both groove and knob use `ColorScheme-*` CSS classes
  with `fill="currentColor"` — the filled track and knob inner circle
  use `ColorScheme-Highlight`, the unfilled track uses `ColorScheme-Text`
  at 25% opacity, and the knob outer ring uses `ColorScheme-Background`.
  This makes the slider automatically follow the per-variant accent
  without hardcoded hex values.

#### Switch / toggle (`widgets/switch.svg`)

The on/off switches in Plasma popups (Wi-Fi, Bluetooth, airplane mode…),
styled like Windows 10's toggle, measured in the VM (Settings, both modes,
2026-12-06). Both themes' files are **generated** by
`scripts/gen-switch-svg.py`; edit the script, then run
`tests/theme/check-switch.py`, which renders the real Plasma switch and
fails if anything but accent shows around the on-pill.

| State | Windows 10 | Ours |
|---|---|---|
| Off | 44×20, 2 px outline and 10 px knob 3 px inside it, `#CCCCCC` (dark) / `#333333` (light) | the same (`ColorScheme-Text` at 80 % / 90 %) |
| On | accent pill, white 10 px knob 5 px from its end | the same |
| Off, hovered | outline and knob white / black | knob only |
| Pressed | pill filled `#999999` / `#666666`, white knob | knob turns the text colour (white / black) |
| On, hovered | pill 10 % darker (dark) / 30 % lighter (light) | knob turns the text colour |

Plasma's `SwitchIndicator.qml` has one element for the off frame and one
for the on frame, with no hover or pressed variants, and its hover and
pressed knobs are shared by both states: only the knob can show them, in
the text colour (right for every dark-mode state and for light mode's off
switch; Windows 10's on knob stays white in light mode).

Geometry: the switch is 47 px (`hint-bar-size`); Plasma draws the off
frame from x 1 and the on pill from x 2, so the off outline starts 1 px
into its frame and both cover Windows 10's 44 px. The knob's box is
23 px, which puts one knob drawn at x 12 exactly where Windows 10 has it
in both states. Plasma always draws the off outline under the on pill;
both have Windows 10's shape, so the outline's antialiased edge shows
faintly through the pill's (up to ~46 levels, invisible at 100%), which
`check-switch.py` allows while still catching an outline that peeks out.
Insetting the outline instead made its ends step into the straight edges.
There is no knob shadow.

#### Text field (`widgets/lineedit.svg`)

Plasma's text fields (search fields, passwords in the network popup…),
styled like Windows 10's text box, measured in the VM (Settings' search
field, both modes, 2026-12-06). Both themes' files are **generated** by
`scripts/theme/lineedit.py` (`verify-all.sh` fails on a hand edit).

| State | Border (2 px, square) | Fill |
|---|---|---|
| Rest | text colour 40 % | black (dark) / white (light) at 40 % |
| Hovered | text colour 60 % | the same at 60 % |
| Focused | accent | unchanged (dark) / white (light) |

The text starts 12 px in (the border and WinUI's 10, 3, 6, 5 padding);
the field is Windows 10's 32 px tall with Plasma's 10 pt text (a pixel
more padding above and below than WinUI's, for its 18 px line instead of
Windows' 20 px).
Plasma draws the hover frame over the resting one, so it adds a third
(40 % + 60 % / 3 = 60 %), and the focus frame over both. Windows 10's
focused dark-mode field is white with black text; Plasma keeps the
theme's white text, so ours keeps its dark fill and shows only the accent
border.

#### Taskbar (`widgets/tasks.svg`)

Generated, in full, by `scripts/theme/tasks-frames.py` (`verify-all.sh`
fails on a hand edit). Windows 10 tiles, measured in a Windows 10 22H2
VM at 100%: flat, square, filling the task button's tile; the same on
every panel edge (no `north-`/`west-`/`east-` frames). The taskbar is
`#101010` dark and `#EEEEEE` light (`solid/` and `translucent/`
`panel-background.svg`).

| State | Dark (white over `#101010`) | Light (white over `#EEEEEE`) |
|---|---|---|
| Running, in the background / minimized | no tile | no tile |
| Hover (also a hovered pinned app) | 10% (39) | 41% (245) |
| Active | 15% (51) | 59% (248) |
| Active + hover | 23.5% (71) | 82% (252) |
| Wants attention | `#995219` (`#A35C23` hovered) | `#FCB57C` (`#FDB67D` hovered) |
| Progress (fills from the left) | `#06B025` at 45% | 35% (not measured) |

The progress fill is as long as the running bar: inset at both ends
while the window is in the background, full while it is active or
hovered, animated with it (Task.qml takes `TaskIndicator`'s inset).

The running bar is drawn by Icon Tasks (`TaskIndicator.qml`) with
colours from elements here:

| Element | Dark | Light |
|---|---|---|
| `indicator` (the bar) | `#76B9ED` | `#0078D7` |
| `indicator-hover` | `#83C0EF` (lit like the tile) | `#0078D7` (not lit) |
| `indicator-attention` | `#FF7200` | `#FF7200` |
| `stack-back` / `stack-seam` (on the tile) | black 20% / 40% | none / black 10.6% |
| `stack-bar-back` / `stack-bar-seam` (on the bar) | black 20% / 40% | white 40% / black 7.5% |

- **No group expander** — the `group-expander-*` groups are empty;
  Windows shows no plus on grouped buttons.

#### Icons

165 SVG icon files inherited from Win11OS-dark. A few icons
(`caffeine.svg`, `microphone.svg`, `update.svg`) have their own
embedded color schemes; these are intentional and not modified.

### Aurorae Window Decoration

Location: `aurorae/windows-modern-{dark,light}-aurorae/`. Every SVG is
generated by `scripts/theme/aurorae-frames.py` (`verify-all.sh` fails on
a hand edit); sizes are in the `*auroraerc`.

Measured in a Windows 10 22H2 VM at 100% (dark: File Explorer in dark
app mode; light: Notepad):

| | Dark | Light |
|---|---|---|
| Caption, active | `#000000` | `#FFFFFF` |
| Caption, inactive | `#2B2B2B` | `#FFFFFF` |
| Border (1 px, translucent), active | `#3A3A3A` at 67% | `#262626` at 66% |
| Border, inactive | `#505050` at 49% | `#565656` at 50% |
| Title text, active / inactive | `#FFFFFF` / `#AAAAAA` | `#000000` / `#999999` |
| Glyphs, active / inactive | `#FFFFFF` / `#808080` | `#000000` / `#999999` |
| Button hover / pressed | white 10% / 20% | black 10% / 20% |
| Close hover / pressed | `#E81123` / `#F1707A`, white glyph | same |

Pressed colours are Windows 10's documented values, not measured.

The border values are what Windows 10's border looks like over a
background without shadow (Notepad, measured against the same screen
with the window minimized): Windows draws the border over the window's
own shadow, KWin draws no shadow under a window. Over white the active
border is `#707070`. File Explorer in light mode paints over its border
(no visible border while active); Notepad, Settings and inactive
windows show it.

#### Shadow

Measured pixel by pixel in `scripts/theme/win10-shadow.json` (a File
Explorer window alone over the wallpaper, divided by the same screen
without it). Active, it reaches 17 px left, 16 up, 21 right and 22 down
(`Padding*`), darkest beside the edge: 16% left, 16% top, 22% right,
23% bottom. Inactive, about 12 px, 11–21%. Near a corner it fades over
about 15 px along each edge.

Aurorae turns what the frame draws in the padding into the window's
KWin shadow, so `decoration.svg` is made of pixel images (embedded PNGs),
one per frame piece and state. KSvg draws a corner at the size of the
edges beside it: the corner pieces reach down the caption and 16 px
along the top and bottom inside the window, where the client hides
them, to hold the fade near the corner.

#### Hover animation

A button's light fades in and out (`Animation=150`, ms). Windows 10
fades in over about 150 ms and out over about 200 ms, quickly at first
going in and slowly at first going out; Aurorae has one linear time for
both.

#### Restored window

```
 1 px border, then a 29 px caption (TitleEdgeTop=1, TitleHeight=29)
 app icon 16 px, 9 px from the window's left edge (TitleEdgeLeft=9,
   ButtonWidthMenu=16), title ink from 30 px (TitleBorderLeft=5)
 buttons 46 × 29, ending inside the right border (TitleEdgeRight=1)
```

- A hovered or pressed button is lit except its first column (45 px).
- Glyphs are 10 px drawn with a 1 px line, in the 46 × 29 button:
  maximize a square at x 18–27, y 9–18; minimize x 19–28 on row 14;
  close a cross over the square's box; restore two 8 px squares.
- The close cross is antialiased as Windows 10 draws it: the diagonal's
  pixels at 97%, the pixels beside them at 20% for a dark cross on a
  light caption, 37% for a light one on dark or on red (ends 100% /
  79%). A plain 1 px line looks too thin beside it.
- Between buttons, the unlit first column is the only gap: the close
  button is lit up to the right border and every button from the row
  under the top border.
- Title font: Segoe UI 9 pt (`kdeglobals [WM] activeFont`, set by
  `install-fonts.sh`; KWin reads it at login). It matches Notepad's title
  to the pixel; the 10 pt UI font is 8% wider and a row taller.
- Buttons Windows 10 does not have (keep above/below, shade, help, all
  desktops, exclude from capture) keep their own drawings in the same
  46 px frames.

#### Maximized window

```
 a 22 px caption: TitleHeightMaximized=29 with TitleEdgeTopMaximized=-3
   and TitleEdgeBottomMaximized=-4 (Aurorae makes a caption at least
   one button tall)
 buttons 4 px higher than the title (ButtonMarginTopMaximized=-1),
   ending at the screen's edge (TitleEdgeRightMaximized=0)
 icon at x 2, title ink from 23 px (TitleEdgeLeftMaximized=2)
```

Known differences: Windows 10 lights a maximized window's buttons over
21 rows, ours over the whole 22 px caption, and its icon is 1 px lower
(Aurorae places the icon with the buttons). Windows 10 leaves 2 unlit
columns right of a maximized window's close button, but its window runs
past the screen's edge, so the button still takes a click on the last
pixel. Ours ends at the edge, lit to it: the pointer pushed into the
top-right corner must close the window. (Likewise its app icon reaches
the top-left corner; ours starts 2 px in, since Aurorae v2 draws the
icon at the button's full size.) Maximized windows have no
shadow, as on Windows 10.

`BorderSize=Tiny` is set in kwinrc by `install.sh`.

### C++ Window Decoration (KDecoration3)

Location: `kdecoration/`, installed by `./install.sh decoration` (which
selects it in KWin; `uninstall.sh decoration` puts the previous
decoration back). Same measurements as the Aurorae theme above
(`kdecoration/metrics.h`), the same shadow data
(`scripts/theme/win10-shadow.json`, built into the plugin) and the same
drawings for the buttons Windows 10 does not have (`kdecoration/glyphs/`).
Restored, it draws every pixel as the Aurorae theme does, dark and light,
active and inactive.

What a C++ decoration does that Aurorae cannot:

- **The window's own colours.** The caption takes the window's
  background (its palette's `Window` colour), so the title bar runs on
  into the window; the title and glyphs take its text colour
  (`WindowText`). The palette is the colour scheme the window was given:
  the global one, an app's own (KDE apps with a colour scheme menu) or a
  window rule's "Titlebar color scheme". The schemes' `[WM]` title bar
  colours are not used (one fixed colour for every window; Aurorae and
  Breeze still use them). Inactive, the title is 40% (light) or 60%
  (dark) of the way from the caption to the text colour (Windows 10:
  `#999999` on white, `#AAAAAA` on `#2B2B2B`), the glyphs 40%. The
  border uses the dark or light values by the window's background.
- **Maximized, as on Windows 10:** buttons lit over 21 rows, drawn 2 px
  short of the screen's right edge while the last one still takes the
  edge pixel; the icon at rows 3–18; the top-left corner pixel opens the
  window menu.
- **Hover fades in over 150 ms and out over 200 ms.**
- **Windows' minimize / maximize rule:** a window that can do only one
  shows both buttons, the other disabled (30% glyph).
- Resize from 7 invisible px beside and below a window (Windows 10's)
  and 3 above its top border.
- No shadow while maximized, as on Windows 10 (it would fall on the
  taskbar).
- **Fractional scaling** (125%, 175%...): sizes and positions are snapped
  to the device's pixels (KDecoration3's `snapToPixelGrid`, as Breeze),
  so 29 px at 175% is 51 device px, and the border stays one device pixel.
  The glyphs are laid out in device pixels: a 10 px box scaled and
  rounded (18 px at 175%), lines 1 px up to 150% and 2 px above, the
  close cross as two antialiased diagonals (the measured pixel art only
  at 100%). Windows 10 was measured at 100% only: the scaled line width
  and the 1 px border are choices, not measurements. The shadow is
  scaled by KWin.

KWin keeps a decoration plugin it has loaded until logout. Try changes in
a nested KWin instead: `kdecoration/README.md` has the commands and a map
of the code.

### Kvantum Qt Style

Location: `Kvantum/Windows-modern/`

SVG-based Qt widget theme. The directory contains the base light theme
(`Windows-modern.kvconfig` / `.svg`) and its dark variant
(`Windows-modernDark.kvconfig` / `.svg`). KDE switches between them
automatically by using the `-dark` widget style: `windowsmodern` /
`windowsmodern-dark` (Windows Modern's build of Kvantum, below) when it
is installed, Kvantum's own `kvantum` / `kvantum-dark` otherwise.

#### Windows Modern's build of Kvantum (`kvantum-style/`)

At a fractional scale (125%, 150%, 175%) Kvantum draws each piece of a
frame into a logical rectangle that starts and ends between screen
pixels. Its 1 px borders then come out 1 screen pixel on one side and 2
on the other, depending on where the widget sits, and elements drawn
with an opacity (disabled widgets) are smoothed. The theme cannot fix
that, so `kvantum-style/` builds Kvantum's style plugin
(`third_party/kvantum`, a submodule pinned to a release) with
`kvantum-style/patches/`:

- `0001-device-pixels.patch`: at a fractional scale, a frame, its
  interior and each element are drawn in screen pixels. The frame's
  outer box is rounded to the pixel grid, and each frame width becomes a
  whole number of screen pixels (at least one): a 1 px border is 2
  screen pixels on all four sides at 175% (1 at 125%, 2 at 150%), and
  the interior starts exactly where the border ends. Integer scales draw
  exactly as before.
- `0002-own-style-name.patch`: the plugin's style keys are
  `windowsmodern` and `windowsmodern-dark`, so it installs beside the
  stock Kvantum (`styles/libwindowsmodern.so`) instead of replacing a
  distribution's file, and a Kvantum update cannot undo it. It reads the
  same themes and settings (`~/.config/Kvantum`, Kvantum Manager).
- `0003-menu-column.patch`: a menu's (QMenu's) check marks and icons
  share one leading column, as in Windows 10, present only when an item
  shows an icon or can be checked. Kvantum kept a column for icons
  whenever an action had one, also with System Settings' "Show icons in
  menus" off (Qt counts hidden icons), and a second one for check marks:
  up to two empty columns before the text. A checkable item shows its
  check mark, not its icon; both are centred across the column and on
  the middle of the text's capitals, not of the row (Segoe UI's capitals
  sit about a pixel below the row's middle, so centred icons looked
  high), so icons line up with their text.
- `0004-qtquick-spinbox.patch`: QtQuick spin boxes (qqc2-desktop-style:
  System Settings, Kirigami apps) cut their number off. qqc2 takes a
  spin box's height from the style's line edit size and pads the text by
  a fixed 6 px above and below (Breeze's line edit frame); this theme's
  thin frame gave 22 px, 10 px for 17 px of text. Without a widget, the
  line edit is now at least a line of the font plus that padding (29 px
  at 100%), and the spin box's edit field starts at the line edit's text
  inset (qqc2 put the text on the border), its frame still drawn from
  the edge, as Kvantum already does for LibreOffice. Widgets unchanged.

`./install.sh kvantumstyle` builds and installs it (pkexec) and selects
it; `./install.sh all` does too. The global themes still name `kvantum`
(they must work without the build): applying one from System Settings
falls back to the stock plugin until `./install.sh kvantumstyle` runs
again. Apps keep the style they started with. `tests/kvantum/render.py`
renders with this build (`--stock` for Kvantum's own, `--scale 1.75`).
To move to a new Kvantum release, check out its tag in
`third_party/kvantum` and refresh the patches.
Based on the **Fluent** Kvantum theme by
Vince Liuice (itself derived from KvAdapta by Tsu Jan), with colors
remapped to authentic Win11 values. The Fluent base was chosen over
the previous KvAdapta/Materia base because it already ships Win11
proportions (`check_size=20`, `progressbar_thickness=10`,
`spread_menuitems=true`, `attach_active_tab=true`,
`toolbutton_style=0`, `merge_menubar_with_toolbar=false`) and a
cleaner SVG element set (`flatbutton`, `tbutton`, proper inactive
text colors, fuller frame definitions).

#### Buttons, combo boxes and text fields (Windows 10)

`scripts/theme/kvantum.py` replaces the `button`, `combo` and `lineedit`
elements of both SVGs with square, whole-pixel frames, and sets their
frame widths in the `.kvconfig` files; `verify-all.sh` checks they match.
`tests/kvantum/render.py OUT` builds a small Qt Widgets window
(`tests/kvantum/controls.cpp`) and renders it offscreen with a copy of
the theme, one PNG per state, for both variants.

Light is Windows 10's Win32 controls (Folder Options, a folder's
Properties; measured in the VM at 100%):

| Control | Rest | Hovered | Pressed | Disabled |
|---|---|---|---|---|
| Button, combo | `#ADADAD` border, `#E1E1E1` fill | accent border, `#E5F1FB` | `#005499`, `#CCE4F7` | `#BFBFBF`, `#CCCCCC` |
| Default button | 1 px accent border (Windows: 2 px) | as a button | as a button | — |
| Text field | `#7A7A7A` border, white | (none: see below) | focused: accent border | `#CCCCCC` |

Windows 10 has no dark Win32 controls, so the dark variant applies the
same rules to dark colours: Explorer's dark search box (`#535353` on
`#191919`, measured) for text fields, `#333333` buttons lit by the accent.

Check boxes and radio buttons are 13 px, in `#333333` on white, `#0078D7`
when hovered, `#CCCCCC` when disabled; the check, ring and dot are shapes
following Windows' (see "Marks are shapes" below).

Tabs (Folder Options): the selected tab is white, open into the page and
2 px taller; the others show the window's colour with the same `#D9D9D9`
border, `#D8EAF9` when hovered. Every tab has a 3 px top frame whose
upper 2 px only the selected one paints.

Toolbar buttons (`[ToolbarButton]`, `tbutton`), flat tool buttons
(`[PanelButtonTool]`, `flatbutton`) and menu bar items (`menubaritem`):
Device Manager's toolbar and Notepad's menu bar (measured): flat at
rest, `#E5F3FF` with a 1 px `#CCE8FF` border hovered, `#CCE8FF` with
`#99D1FF` held, open or checked; square. Windows' toolbar buttons are
23 × 21 round a 16 px icon; KDE's toolbars hold 22 px icons, so ours are
larger. Menu bar items have the text 8 px in from their edges and no
extra height (Fluent's `min_height` made them 24 px; 20 with our 10 pt
font, Notepad's 19). Dark: Explorer's dark list colours (no dark Win32
toolbars exist).

The drop-down arrow of combo boxes and menu buttons
(`[PanelButtonCommand]`, `arrow-*`) is the Run dialog's thin 10 × 6
chevron, black (white in dark), in a 10 px square.

Group boxes (the Mouse control panel): a square 1 px `#DCDCDC` frame
(`group-normal`; `#3F3F3F` dark), the title on its top line
(`groupbox_top_label=false`).

Scroll bars are Windows 10's desktop bars, always shown: 17 px, an
`#F0F0F0` track, a `#CDCDCD` thumb 1 px in from the sides (`#A6A6A6`
hovered; `#606060` dragged, Windows' value, not measured), arrow buttons
with a `#606060` chevron (`#DADADA` and black when hovered). An arrow
that cannot scroll further looks the same (Windows doesn't grey it;
Kvantum calls it `disabled`). They replace the thin overlay (transient)
scroll bars.

Progress bars: 15 px, a 1 px `#BCBCBC` border round `#E6E6E6`, filled
green `#06B025` (Windows 10's desktop bar; its standard colours, not
measured).

Menus (Explorer's context menus, both modes, measured): opaque and
square, a 1 px `#A0A0A0` border with 4 px inside it above and below and
2 px at the sides, items lit flat inside that (`#FFFFFF` light, `#414141`
dark; `spread_menuitems=false`), separators a 1 px line (`#919191` /
`#808080`) in a 7 px row, 8 px in from the items' sides, and Windows' 5 px
shadow to the right and below only. A checked item shows a bare check
and a selected radio item a 6 px dot, in the text's colour, shaped as
Windows' (the desktop's View menu) at `check_size`; unchecked ones
show nothing. A submenu's arrow is Windows' thin 13 px chevron
(`menuitem-right-*`, `[MenuItem] indicator.size=13`). Menu text is black
(light) or white (dark); disabled text is Windows' `#6D6D6D` in both modes
(`disabled.text.color`, so every disabled label in apps uses it).

The dark variant derives what Windows 10 has no dark version of (tabs,
scroll bars, progress bars, check boxes) from the same rules.

Kvantum limits:

- **Marks are shapes, not Windows' pixels** (sharp at 175% over exact at
  100%): Kvantum stretches each element to the device size, and one SVG
  cannot be both. Checks, radio rings and dots, and every arrow and
  chevron (combo, scroll bar, sort, spin, tool button and submenu arrows)
  are lines, polygons and circles that follow the measured glyphs' size,
  position and weight (`GLYPHS` in `scripts/theme/kvantum.py`): close to
  Windows' pixels at 100%, clean when scaled. Copied pixel art (its
  antialiasing kept as opacity) blurred into a patchwork at 175%. With
  the stock Kvantum, 1 px borders are sharp but uneven at 175% (1 or 2
  screen pixels); Windows Modern's build makes them 2 on every side.

- **No pressed check box or radio**: Kvantum draws a held one hovered
  (Windows: `#005499` on `#CCE4F7`).
- **Scroll buttons have no background element**: Kvantum draws only the
  arrow, so each `scrollarrow-*` element is the whole 17 px button.
- **A hovered menu item is `toggled`** to Kvantum, and a missing state
  falls back to `normal`; `menuitem-normal` is empty.
- **Composited menus are drawn from `menu-shadow-*`**, over the frame and
  the shadow depth together (`menu-normal-*` only without compositing), so
  those elements carry the shadow, then the border and padding.
- **Stretched edges are drawn as runs**, never as single pixels: Kvantum
  scales each edge element to its length, and the seams between 1 px
  rects would land between screen pixels (faint marks along a menu).
- **No menu arrows on tool buttons, but split buttons keep theirs**:
  Kvantum draws a split button's arrow from `[DropDownButton]`, which
  combo boxes share, so hiding it hides theirs too.
- **Qt Quick spin boxes are clipped** (System Settings' number fields):
  for a control without a widget Kvantum sizes the field to its text,
  and KDE's Qt Quick SpinBox pads its text 6 px above and below inside
  that. No theme key reaches that path; it needs a Kvantum change.
- **The rubber band follows the palette's selection colour**, not the
  theme (`CE_RubberBand`).
- **Spin buttons have no frames**: Windows 10 stacks two framed 15 × 9
  buttons (`#ACACAC` border, a grey gradient; `#7EB4EA` and pale blue
  hovered, `#569DE5` pressed, measured), but Kvantum draws stacked
  buttons as one square arrow each, over the field. Side by side they
  could have frames; the stacked arrows were chosen instead.
- **Slider thumbs are 18 px across, all rectangles**: Kvantum makes the
  thumb's thickness even (Windows: 19), and a thumb without ticks square
  unless the theme has no `slidercursor-tickless-*`; without those, a
  slider with ticks gets the same rectangle (Windows points it at them).
- **The sort arrow sits at the label's end**, vertically centred;
  Explorer centres it above the label.
- **Menu items are the font's height + 8 px** (Qt's minimum): 25 px with
  a 10 pt font, where Windows' Segoe UI 9 pt gives 22.
- **The submenu arrow sits 2 px left of Windows'**: Kvantum keeps 2 px
  between it and the item's text area (`frame.right`, which the text
  also uses).
- **No hover on a scroll arrow that cannot scroll further**: Kvantum
  draws such an arrow `disabled` whatever the pointer does. It still
  clicks; Windows lights it as usual.
- **The separator is stretched to its row**, so its 8 px insets are exact
  only at `SEPARATOR_W` (a Dolphin menu's width) and scale with the menu.
- **Submenus open against the parent's border** (on Wayland Kvantum
  anchors them at its right edge, and `submenu_overlap` only applies on
  X11): Windows overlaps them by 5 px and lines up their first item with
  the hovered one; ours sits 5 px lower, level with the hovered item's top.
- **No hovered text field.** Kvantum draws a line edit at rest or
  focused only (Windows 10 darkens a hovered field's border to `#171717`).
- **The default button's border is 1 px** (Windows: 2 px). Kvantum draws
  `button-default-*` in place of the button's frame, over the state's
  interior, so a 2 px accent border needs 2 px frames on every button
  (the border, then a pixel of fill), whose inner edge blurs at 175%.
  Buttons have 1 px frames; the default one a 1 px accent border.

#### List and file selection

Explorer, measured in both modes; Kvantum's `itemview-*` states map onto
Windows' (`focused` hovered, `pressed` selected in a focused view,
`toggled` selected in an unfocused one, `-inactive` in an inactive window):

| | Hovered | Selected (also hovered) | View or window not focused |
|---|---|---|---|
| Light | `#E5F3FF` | `#CCE8FF`, 1 px `#99D1FF` border | `#D9D9D9` |
| Dark | `#4D4D4D` | `#777777`, 1 px `#3C3C3C` border | `#333333`, 1 px `#232323` border |

Dolphin writes a selected file's name in the palette's highlighted-text
colour (with every style but Breeze), so the light palette's is black
(`highlight.text.color`, and `[ItemView]`'s selected text), with
`inactive.highlight.color=#D9D9D9`. `highlight.color` stays Windows' blue
`#0078D7`: Kvantum draws the rubber band in it (a 1 px border, filled at
20 %; Windows: `#0066CC` at 33 %, measured). Text selected in fields is
therefore black on blue (Windows: white). Dolphin paints the rubber band
beneath its items, so the item fills are translucent, each the least
opaque colour that gives Windows' value over the view's background
(`base.color`). Rows don't alternate (`alt.base.color` is `base.color`),
as in Explorer. `scripts/theme/kvantum.py` writes all of these.
The item frame is 1 px (`[ItemView] frame.*=1`): a 2 px one (border,
then a pixel of fill) blurred the border's inner edge at 175%. Rows are
23 px with a 10 pt font (Explorer's Details rows: 21 px apart, 22 with
their border; Dolphin sizes its own rows).

Tree arrows (Explorer's navigation pane, measured in both modes): a thin
7 × 4 caret about 1.4 px thick, pointing right for a closed folder and
down for an open one, black (white in dark) at 35% closed and 75% open;
hovered, `#1CC4F7` (75% closed, solid open). `tree-plus-*` (closed) and
`tree-minus-*` (open), `[TreeExpander] indicator.size=9`; no branch
lines (`tree_branch_line=false`), as in Explorer. Windows shows the
arrows only while the pointer is over the pane; Kvantum always shows
them.

Keyboard focus (Win32 dialogs, measured): a 1 px dotted rectangle, every
other pixel `#0F0F0F` (`#F0F0F0` in dark), around a check box's or radio
button's label and inside a focused button. `[Focus] frame.patternsize=2`
tiles the 2 px edges (a dot and a gap) instead of stretching them; at
175% the dots are 2 screen pixels, 4 apart (soft-ended with the stock
Kvantum). Fluent drew none.

Splitters and the resize grip stay invisible and the status bar has no
frame, as in Explorer. Docks (floating panels only) and toolbox tabs keep
Fluent's look: Windows 10 has neither.

Tooltips (Explorer, measured in both modes): square and opaque, a 1 px
`#767676` border, white with `#575757` text (light) or `#2B2B2B` with
white text (dark), and the menus' shadow; the text sits 4 px inside the
border (Kvantum uses one frame width for every side; Windows: 5 at the
sides, about 2 above).

Tool buttons whose menu opens on a long press (Dolphin's back and
forward) show no menu arrow, like Explorer's: `[ToolbarButton]` and
`[PanelButtonTool] indicator.size=0` (Kvantum sizes that arrow from it).
A split button's arrow (Dolphin's view mode) comes from
`[DropDownButton]`, shared with combo boxes, and stays: without it the
split part would be an empty strip. `tarrow-*` (Explorer's 7 × 5
chevron) is still drawn, for tool buttons Kvantum gives an arrow.

Column headers (Explorer's Details view, measured in both modes): 25 px,
no fill, a 1 px separator at each column's end (`#E5E5E5` light,
`#636363` dark), labels `#4C607A` / `#DEDEDE`. A hovered column fills
flat `#D9EBF9` / `#434343`, a pressed one `#BCDCF4` / `#838383`, both
over the column's own separator: with no `header-separator` element,
Kvantum draws each separator from its column's frame (`header-<state>`'s
right part). The fills are opaque (Kvantum paints that edge twice). The
sort arrow is Explorer's thin 9 × 5 chevron (`harrow-*`, `#595959` /
`#ACACAC`), ^ for ascending: Qt calls ascending `SortDown`, so the
`-down-` element holds it.

Sliders (Windows 10's trackbar, measured in Mouse settings): a 4 px track,
a 1 px `#D6D6D6` border around `#E7EAEA`, the same on both sides of the
thumb; the thumb 11 px long in the accent, `#171717` hovered, `#CCCCCC`
pressed; ticks `#C4C4C4`, 1 × 3 px. Windows has no dark trackbar: the
dark variant uses a `#6B6B6B` border, `#404040` fill, a `#F2F2F2` hovered
and `#6D6D6D` pressed thumb (not measured). The disabled thumb (`#CCCCCC`)
is not measured either.

Spin boxes: stacked arrows (`vertical_spin_indicators`), Windows 10's
black 5 × 3 triangles (white in dark, `#6D6D6D` disabled) at Windows'
place: 5 px below the field's top and above its bottom, 5 px from its
right border (measured on the screen saver's delay field).

#### Compositing model

Windows 10's apps are opaque (its Transparency effects are for Start,
the taskbar and the Action Center only), so both variants have
`translucent_windows=false`, `blurring=false`, `popup_blurring=false`
and, in `[Hacks]`, `blur_translucent` and the `transparent_*_view` keys
off; `scripts/theme/kvantum.py` sets them and `./install.sh
transparency` leaves Kvantum alone. `composite=true` stays: Kvantum
draws a menu's shadow (`menu-shadow-*`) only on a composited popup.

#### `[GeneralColors]` palette

The Fluent neutrals were replaced with authentic Win11 values sourced
from WinUI 3. The accent is Windows 10's `#0078D7` in both modes
(Windows 11 used a lighter shade in dark mode and a darker one in
light mode). The accent is baked into the
SVG indicator elements (checkbox marks, radio dots, progressbar fill,
focus rings).

| Token | Dark | Light |
|---|---|---|
| `window` | `#202020` | `#F9F9F9` |
| `base` / `alt.base` | `#2C2C2C` | `#FFFFFF` / `#F8F8F8` |
| `button` | `#2C2C2C` | `#F3F3F3` |
| `light` (hover) | `#3F3F3F` | `#E9E9E9` |
| `mid.light` | `#3F3F3F` | `#E9E9E9` |
| `dark` | `#1F1F1F` | `#E5E5E5` |
| `highlight` / `link` | `#0078D7` | `#0078D7` |
| `inactive.highlight` | `#0078D774` | `#0078D774` |
| `text` | `#FFFFFF` | `#1E1E1E` |
| `disabled.text` | `#5A5A5A` | `#A0A0A0` |

Per-section `text.*.color` values throughout the config follow the
same mapping (dark = `#FFFFFF`, light = `#1E1E1E`), with `#ffffff`
preserved for pressed/toggled states (white-on-accent) and the
accent (`#0078D7`) for GroupBox
focus labels.

#### Key `[%General]` behavior

Inherited from Fluent (already Win11-correct):
- `spread_menuitems=false` (set by `scripts/theme/kvantum.py`) — items
  inside the menu's padding, as in Windows 10. When true, Kvantum also
  counts the frame as shadow and misplaces submenus.
- `attach_active_tab=true` — active tab attaches to content below.
- `merge_menubar_with_toolbar=false`, `toolbutton_style=0`.
- `progressbar_thickness=10`, `check_size=20` (Win11 proportions).
- `transient_scrollbar=true` (auto-hide scrollbars).
- `animate_states=false` (Fluent disables state animations).
- `left_tabs=true`, `combo_as_lineedit=true`, `combo_menu=true`.
- `x11drag=menubar_and_primary_toolbar`.

#### `[Hacks]`

Inherited from Fluent: `transparent_ktitle_label=true`,
`transparent_menutitle=true`,
`transparent_arrow_button=true`, `respect_darkness=true` (both
variants), `force_size_grip=true`, `iconless_pushbutton=false` (both
variants), `single_top_toolbar=true`, `kcapacitybar_as_progressbar=true`.

#### SVG element fills

The Fluent SVG fills were remapped to Win11 neutrals. The accent was
Windows 10's `#0078D7` in both variants. Key
mappings:

| Fluent color | Win11 target | Role |
|---|---|---|
| `#2B2B2B` | `#2C2C2C` | base/button/control backgrounds |
| `#333333` | `#2C2C2C` (dark) / `#F9F9F9` (light) | menu body, dock, header |
| `#3C3C3C` | `#3F3F3F` | header/dock borders |
| `#dedede` | `#FFFFFF` (dark text/icons) | secondary text, unchecked marks |
| `#000000` | unchanged | bevel/shadow overlays (translucent) |
| `#0078D4` | `#0078D7` | accent (checkbox/radio marks, progress, focus) |
| `#202020` | unchanged | window/menubar/titlebar bg (dark) |
| `#f04a50` | `#C42B1C` (close) / text color (others) | mdi caption-button hover glyphs |
| `#0078D4` (pressed) | text color | mdi caption-button pressed glyphs |
| `#b74aff` | unchanged | shadow hint markers (arbitrary) |

Shadow elements (`menu-shadow-*`, `tooltip-shadow-*`) use gradient
fills and `#343031`/`#26272a` shells — left intact as they render
correctly under compositing.

### Color Schemes

Location: `color-schemes/WindowsModern{Dark,Light}.colors`

KDE color scheme files defining system-wide colors for widgets,
selections, tooltips, etc. Rewritten with Win11 values:
`ColorScheme=WindowsModernDark` / `WindowsModernLight` (the previous
`McMojave` / `McMojaveLight` leftovers were removed). Dark uses
`BackgroundNormal=32,32,32` for windows and `44,44,44` for buttons;
light uses `249,249,249` / `243,243,243`. Selection, focus and links
are Windows 10's accent `0,120,215` (`#0078D7`) in both, as Windows 10
draws its accent marks in both modes (links, focus borders, selection
bars; measured in Settings 2026-12-06). Selection text is white in dark
and black in light, the same as Kvantum's palette for widget apps: in
QtQuick lists (System Settings, Kirigami) Kvantum draws the selected row
(light grey in the light theme) and Kirigami takes the text colour from
this scheme, so white text on the grey row was unreadable. Windows 10's
pale (light) and deep (dark) list-selection fills derived from it are
not used: Plasma has one highlight colour for lists and controls.

### Look-and-Feel

Location: `plasma/look-and-feel/org.kde.windowsmodern.{dark,light}/`

The `contents/defaults` file wires everything together:

```
[kwinrc][org.kde.kdecoration2]
library=org.kde.kwin.aurorae
theme=__aurorae__svg__windows-modern-{dark,light}-aurorae

[plasmarc][Theme]
name=Windows-modern-{dark,light}

[kdeglobals][Icons]
Theme=windows-modern

[kdeglobals][General]
ColorScheme=WindowsModern{Dark,Light}

[kwinrc][WindowSwitcher]
LayoutName=org.kde.windowsmodern.alttab
```

Each package also contains
`contents/layouts/org.kde.plasma.desktop-layout.js`, the Plasma 6
desktop layout script for the default `org.kde.plasma.desktop` shell.
When the global theme is applied and the user opts in to the theme's
desktop layout, this script first removes any existing panels and then
creates the Windows Modern Panel (see the Panel layout template section
above) with the Win11-style centered taskbar, start menu, system tray,
clock, and show-desktop sliver.

### Alt+Tab window switcher

Location: `plasma/windowswitcher/org.kde.windowsmodern.alttab/` — a KWin
TabBox layout (`KPackageStructure: KWin/WindowSwitcher`), installed to
`~/.local/share/kwin/tabbox/` and selected via `kwinrc [TabBox] LayoutName`.
`main.qml` only hosts the popup: frameless (`backgroundHints:
NoBackground`), transparent and as large as the screen's work area, so
it never moves or resizes (a window resized and moved every frame
jitters on Wayland); `SwitcherView.qml` draws and animates the backdrop
inside it, and holds all the visuals.

Windows 10's, measured in a Windows 10 22H2 VM at 100% (1920 × 1080,
two, seven and twelve Explorer windows):

| Element | Spec (at 100% scale) |
|---------|----------------------|
| Backdrop | `#181818` at 85% (no blur, border, corners or shadow); centred in the work area (above the taskbar: `KWin.Workspace.clientArea`, the screen when unavailable) |
| Padding | 27 px left, right and below the thumbnails; 29 px above the first row's headers |
| Thumbnails | One height for all, each keeping its window's ratio (clamped 0.5–3); square corners; 12 px apart; rows 16 px apart (thumbnail to next header) |
| Size | Up to 30% of the screen's height (324 px); rows fit 75.3% of the screen's width (1446 px) and 53% of its height. The fewest rows whose thumbnails stay at least 13% of the height (140 px; Windows' threshold lies between 133 and 156 px), else the largest that fit; below 6% the view scrolls. Measured: 2 windows 324 px, 4 windows one row (238 px, though two rows would give 250), 7 windows 240 px (rows of 3 and 4), 12 windows 156 px (two rows of 6) |
| Closing | Recorded in the VM at ~20 ms resolution (bursts at staggered offsets), closing the left, middle and right one of four windows: the closed thumbnail goes at once; its header stays ~90 ms, then fades over ~100 ms; when it is mostly faded (~160 ms) the others slide into place and the backdrop shrinks about its centre, on Windows' decelerate curve, cubic-bezier(0.1, 0.9, 0.2, 1), over ~350 ms (the best fit to the frames; an ease-out cubic fits far worse). Thumbnails keep their size, and the switcher keeps it while no window is added. KWin rebuilds its whole list when a window closes; the cards come from our own list of window ids (`shown`), updated by difference, so the other cards and their live thumbnails are never recreated (a new `WindowThumbnail` is blank for a frame: everything flashed). If the window does not close (it asks to save), its card comes back after 1.5 s. Opening is never animated |
| Rows | Filled from the end, so the earlier rows hold fewer; each row centred |
| Header | 24 px tall, 4 px above the thumbnail: 24 px app icon at the thumbnail's left edge, title 12 px Segoe UI (9 pt) white from 28 px in (cap height 8 px down, baseline 16 px), elided before the close button |
| Close button | 24 px square at the header's right, a 12 px cross of 1 px lines; shown only while the window is hovered; `#BF1321` (Windows' red on the backdrop) under the pointer |
| Selected | 2 px white frame, 4 px around header and thumbnail |
| Hovered (not selected) | 2 px `#C5C5C5` frame around the thumbnail, and a 1 px black line on the thumbnail's edge |

Windows 10's switcher is dark in light mode too, so the colours are fixed
and one package serves both variants. Keyboard: Tab / Shift+Tab are
handled by KWin; Left/Right move by one and wrap; Up/Down move to the
nearest card in the neighbouring row and wrap. Click switches; middle-click
closes a window.

### Session Lock Screen (Meta+L)

Location: `plasma/shells/org.kde.windowsmodern.lockscreen/`

A Windows 11-style session lock screen. kscreenlocker resolves the lock
screen from the **current desktop shell package**
(`org.kde.plasma.desktop`), so this is installed as a complete user-level
overlay of that shell: `install-sessionlock.sh` symlinks every system
`contents/` directory back to the system shell **except** `lockscreen`,
which is replaced with our custom Windows Modern QML. The shell package
is always kept complete — an incomplete shell triggers the ugly Qt widget
fallback. On uninstall, the entire user shell directory is removed.

Files under `contents/lockscreen/`:

| File | Purpose |
|---|---|
| `LockScreen.qml` | Root item (kscreenlocker entry point). |
| `LockScreenUi.qml` | Background, clock, status icons, unlock UI, footer. |
| `MainBlock.qml` | Password entry block (avatar, username, MDL2 field). |
| `NoPasswordUnlock.qml` | Direct unlock when no password is set. |
| `MediaControls.qml` | Idle media playback controls (MPRIS). |
| `config.qml` / `config.xml` | Config UI + schema (clock, media controls). |
| `qmldir` | QML module definition. |

Design (Win11 dark palette):

- **Background**: KDE-configured wallpaper via `WallpaperFader` (same as
  Breeze), with a `#000000` @ 0.45 overlay when the unlock UI is visible.
- **Clock**: Centered, upper-middle. Segoe UI DemiBold 96px time, 24px
  date (`#E0E0E0`). Visible only when idle; fades out when unlocking.
- **Status icons**: Bottom-right, icon-only (network, volume, battery).
  Idle only.
- **Power menu**: `#2C2C2C` fill, `#3F3F3F` border, `#33FFFFFF` item hover.
- **Password field**: 1px border, `#A0A0A0` idle / `#4CC2FF` focus (dark
  accent `SystemAccentColorLight2`).
- **Login button**: `go-next`, `#A0A0A0` idle / `#4CC2FF` hover.
- **Animations**: `Kirigami.Units.veryLongDuration * 2` (~800ms),
  `InOutQuad` easing.

### Boot Greeter / Login Screen (Plasma Login Manager)

Location: `plasma/look-and-feel/org.kde.windowsmodern.dark/contents/lockscreen/`
(theme QML) and `third_party/plasma-login-manager/` (patched upstream
submodule, KDE invent `Plasma/6.6` branch).

The boot greeter (display-manager login screen) is a **patched build of
`plasma-login-manager`**. The patch
(`patches/main-cpp.patch`) makes the greeter's `main.cpp` load our
`Main.qml` from the dark look-and-feel's `contents/lockscreen/` instead of
the bundled qrc resource, trying the system path first then the user path.

| File | Purpose |
|---|---|
| `Main.qml` | Root greeter: blurred wallpaper + dark overlay, clock, login stack, user switcher, footer. |
| `Login.qml` | Login block: avatar, username, password field, GreeterState sync. |
| `SessionButton.qml` | Desktop session selector (Wayland/X11). |
| `KeyboardButton.qml` | Keyboard layout switcher. |
| `faces/.face.icon` | Default avatar. |
| `patches/main-cpp.patch` | Patches `main.cpp` to load our `Main.qml`. |

The greeter QML reuses the same Win11 dark palette as the session lock
screen (clock, power menu, password field colors). The wallpaper defaults
to the Windows Modern dark wallpaper installed system-wide
(`/usr/share/wallpapers/Windows-modern/contents/images_dark/2560x1440.png`);
`install-greeter-live.sh` ensures it exists.

Because this replaces the system login manager, it is **opt-in and not
included in `install.sh all`**:

- `./install.sh greeter` (or `scripts/install-greeter.sh`) — builds the
  patched greeter and installs the theme to the user dir for `--test` mode.
- `sudo bash scripts/install-greeter-live.sh` — installs the patched
  binary system-wide (backs up `/usr/libexec/plasma-login-greeter` to
  `.orig`, requires typed `YES`).
- `./scripts/update-plm.sh [branch]` — updates the PLM submodule, reapplies
  patches, rebuilds.

Revert: `sudo bash scripts/uninstall-greeter-system.sh` (restores from
`.orig` or reinstalls the distro package).

### Icons

Location: `icons/windows-modern/` (gitignored — ~145MB)

Curated Windows-11-style icon theme assembled from multiple upstream
 packs (Eleven, Fluent, Cobalt, Windows-Eleven, Win11, We10X, Fluentwin,
 Windows-Beuty), restructured to a clean freedesktop layout:
 `<size>/<context>/` fixed tiers
(8, 16, 22, 24, 32, 48, 64 + @2x where genuine HiDPI art exists),
`scalable/<context>/` (16-256px), and `symbolic/<context>/`
(8-512px monochrome). The original dual-layout duplication
(parallel `<context>/<size>/` trees with conflicting artwork) was
removed along with 23,340 byte-identical @2x copies, cutting the
theme from 583MB / 98k SVGs to 145MB / 25k SVGs (7,313 unique
names). Orphaned `status/weatheralt/` weather icons were migrated
to `scalable/status/`. `index.theme` rewritten with 88 directory
entries and correct `Context=Categories` (was `Applications`)
labeling. Inherits `breeze-dark,hicolor`. The `icon-theme.cache`
is rebuilt at install time via `gtk-update-icon-cache`.

#### Windows 10's glyphs (`scripts/theme/mdl2-icons.py`)

The monochrome icons that are Windows 10's shell glyphs (Segoe MDL2
Assets: tray, Start, toolbar actions, devices, emblems; see Glyphs in
the Start menu section) are written at two sizes, both on Windows' 16 px
pixel grid (128 font units a pixel), so every straight edge lands on a
whole pixel at 100% and 200%:

- 22 px (`actions/`, `status/`, `devices/`): the 16 px glyph padded 3 px,
  KDE's margin, for toolbars, the tray and the Start menu.
- 16 px (`actions/16/`, `status/16/`, `devices/16/`, `emblems/`): the
  glyph's em is the whole icon, as Windows draws it in menus. Listed
  first in `index.theme`, so a 16 px request (menus, list views, small
  buttons) finds it; the 22 px icon scaled to 16 made its 1 px strokes
  0.7 px wide and blurred them. The battery and the user's own drawings
  have no 16 px version (the 22 px one is used).

MDL2 has almost no hints (6 of its 1138 glyphs): Windows draws it as
designed, so its pixels come from the outlines' own grid. A few glyphs
are drawn half a pixel off that grid (Back and Forward's shafts, the
Power stem): the generator moves a glyph by half a pixel along an axis
whose straight edges mostly fall on .5, so they are one solid pixel
instead of two half-tone ones. At 175% a 1 px stroke is 1.75 screen
pixels and keeps a soft edge, as on Windows.

#### Clear button (`actions/edit-clear-locationbar-{ltr,rtl}.svg`)

Text fields' clear button (Qt Widgets fields through Kvantum, Kirigami
and Plasma fields) is Windows 10's: Explorer's search box draws a 10 × 10
cross with 2 px antialiased strokes, `#8B8B8B` on white and `#777777`
on `#191919` (measured). The icon is those pixels in a 16 px box, in the
text colour at 47 % (one value for both modes: `#949494` light,
`#858585` dark). Explorer also lights the button when hovered (a flat
`#4D4D4D` tile in both modes, `#808080` pressed); Qt and Kirigami draw
only the icon there, so that is not copied.

#### Start-here icon

`places/start-here.svg` is Windows 10's Start logo, its 16 px pixels as
Windows draws them at 100% (measured in the VM). Pixel art stays sharp
only at 100% and its multiples: at 175% each of its 1 px rows lands
between device pixels and blurs. The Start button therefore draws the
logo itself at other scales (`StartLogo.qml`, below).

---

## Install / Uninstall

### Install

Interactive menu (recommended for first install):

```sh
./install.sh
```

Install everything non-interactively:

```sh
./install.sh all
```

Install individual components:

```sh
./install.sh themes      # Aurorae, colors, Kvantum, Plasma themes, wallpapers
./install.sh icons       # Icon pack
./install.sh lookfeel    # Global themes
./install.sh layout      # Panel layout template
./install.sh showdesk    # Show Desktop applet
./install.sh startmenu   # Start Menu applet
./install.sh systray     # System Tray applet (C++ — see below)
./install.sh applets     # All three applets
```

Copies all themes to `~/.local/share/` (user) or `/usr/share/` (root),
then automatically sets `BorderSize=Tiny` in kwinrc and reconfigures
KWin so window decorations have no extra padding.

### System Tray

The System Tray applet is a compiled C++ Plasma::Containment. Install it
with:

```sh
./install.sh systray
```

This builds the `.so`, removes any conflicting KPackage, prunes stale
local copies, and restarts `plasmashell`. Build dependencies are listed
in `plasma/applets/org.kde.windowsmodern.systemtray/BUILD.md`.

### Uninstall

```sh
./uninstall.sh all       # Remove everything
./uninstall.sh themes    # Remove theme components
./uninstall.sh icons     # Remove icon pack
./uninstall.sh systray   # Remove system tray plugin
# ... etc.
```

Removes theme directories and resets `BorderSize` to `Normal`.

---

## Repository Structure

```
windows_modern2/
├── aurorae/
│   ├── windows-modern-dark-aurorae/     # Dark window decoration
│   └── windows-modern-light-aurorae/    # Light window decoration
├── color-schemes/
│   ├── WindowsModernDark.colors
│   └── WindowsModernLight.colors
├── Kvantum/
│   └── Windows-modern/                   # Kvantum Qt style (light + dark variants)
├── icons/
│   └── windows-modern/                   # Curated Win11 icon theme (gitignored)
├── plasma/
│   ├── applets/
│   │   ├── org.kde.windowsmodern.showdesktop/     # Windows 10 Show desktop button
│   │   ├── org.kde.windowsmodern.startmenu/       # Start menu (W10 launcher)
│   │   └── org.kde.windowsmodern.systemtray/      # Win11 system tray
│   ├── desktoptheme/
│   │   ├── Windows-modern-dark/         # Dark plasma theme (165 SVGs)
│   │   └── Windows-modern-light/        # Light plasma theme (165 SVGs)
│   ├── layout-templates/
│   │   └── org.kde.windowsmodern.panel/ # Win11 centered taskbar layout
│   ├── look-and-feel/
│   │   ├── org.kde.windowsmodern.dark/  # Dark global theme (+ boot greeter QML)
│   │   └── org.kde.windowsmodern.light/ # Light global theme
│   └── shells/
│       └── org.kde.windowsmodern.lockscreen/ # Session lock (Meta+L) QML
├── third_party/
│   └── plasma-login-manager/             # Patched PLM submodule (boot greeter)
├── wallpaper/
├── docs/
│   └── STYLE.md                         # This file
├── install.sh
├── uninstall.sh
└── README.md
```

---

## Credits

- Plasma desktop theme based on [Win11OS-kde](https://github.com/yeyushengfan258/Win11OS-kde)
  by yeyushengfan258 (GPL 3.0).
- Win11 color values verified from
  [microsoft-ui-xaml](https://github.com/microsoft/microsoft-ui-xaml)
  theme resources.
- Kvantum theme based on [Fluent-kde](https://github.com/vinceliuice/Fluent-kde)
  by vinceliuice.
- **[mjkim0727](https://github.com/mjkim0727/Eleven-icon-theme)** —
  **Eleven** icon pack.
- **[vinceliuice](https://github.com/vinceliuice/Fluent-icon-theme)** —
  **Fluent** icon pack.
- **[Eisteed](https://github.com/Eisteed/menu-11-next)** —
  **Menu11 - Next** start menu plasmoid, used as a reference for the
  Windows Modern Start Menu (forked from
  [adhec/OnzeMenuKDE](https://github.com/adhec/OnzeMenuKDE)).
- **[Zren / Chris Holland](https://github.com/Zren)** — upstream Show
  Desktop applet (`win7showdesktop`).
- Window decoration, popup SVGs, icon curation, applets, and integration
  by Jeysef.
- Additional icon pack sources are credited in
  [`ATTRIBUTION.md`](ATTRIBUTION.md).

## License

GNU GPL v3
