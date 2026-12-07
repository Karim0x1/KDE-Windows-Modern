# Windows Modern — Product Brief

This file states what the project is for and what it is not. Every new feature,
and every "should we add X?" question, is judged against it.

> **Windows 10 branch (`win10`).** This branch ports Windows Modern from
> Windows 11 to Windows 10, one surface at a time; `main` stays Windows 11.
> Where this brief and a surface not yet ported disagree, the brief wins:
> see [Windows 10 port](#windows-10-port) for what is done.

## Vision

**Sit down at a Windows Modern desktop and feel at home as a Windows user,
on Linux.** It should look, move, and respond like Windows 10, so your
muscle memory just works, with KDE Plasma underneath.

It is a **curated** Windows: Windows 10 as people liked it, and none of the
parts that get in the user's way.

## Who it is for

- People moving from Windows to Linux who want their desktop to keep working
  the way their hands expect.
- Linux users who like the Windows 10 design language (flat, square, crisp)
  and want it done properly, not as a skin.
- The maintainer's own daily driver: if something feels off in daily use, it's
  a bug.

## Principles

1. **Behaviour matters as much as looks.** Keyboard shortcuts, Alt+Tab,
   window snapping, notifications and flyouts count as much as colours and
   icons. A Windows user should rarely hit "that's not where it is" or "that
   key does something else".
2. **Windows 10 is the baseline.** Surfaces look and behave like Windows 10
   (1909 to 22H2): square corners, flat tiles, the left-aligned 40 px
   taskbar. Anything taken from Windows 11 instead needs a reason.
3. **No slop** (see the list below). If a Windows feature exists to sell,
   track, distract, or advertise, it doesn't come along.
4. **Dark and light are equal.** Every surface ships in both variants. A
   light-only or dark-only gap is a bug.
5. **Build on KDE, don't fight it.** Use KWin and Plasma's own mechanisms
   (window-switcher layouts, tiling, effects, look-and-feel packages, global
   shortcuts) wherever they exist. Forks of upstream code (System Tray, Icon
   Tasks) stay as small as possible so they survive Plasma updates.
6. **Never break the user's system.** Every install step is reversible, files
   owned by distro packages are moved aside and restored rather than deleted,
   nothing is built as root, and a failed install leaves the previous state
   intact.
7. **No Microsoft assets are redistributed.** Windows fonts, cursors, sounds
   and wallpapers are not shipped. Use openly licensed equivalents, and use
   the real thing only when the user already has it installed (for example
   Segoe UI).

## In scope

Windows 11 surfaces and behaviours a user reaches for without thinking:

- Taskbar, Start menu, system tray and quick settings, clock/calendar flyout,
  Show Desktop.
- Window chrome, controls, widget style, colours, icons, cursors, typography.
- Alt+Tab, Task View, window snapping and Snap Layouts.
- Notifications (toasts) and the volume/brightness OSD.
- Lock screen and login screen.
- Windows keyboard shortcuts (Win+E, Win+Tab, Win+Shift+S, Win+V, Win+.,
  Win+I, Win+D, Win+L, Win+arrows).
- Small per-app touches so common non-KDE apps match (see `app-decorations/`).

## Out of scope ("slop")

Not added, even on request, unless this brief changes:

- Widgets board / news and interests feed.
- "Recommended" (recent files, suggested apps) in Start.
- Web or Bing results mixed into local search.
- Copilot or any AI/assistant entry point.
- Ads, tips, "get started", promoted apps, suggestions.
- Windows 10 live tiles.
- A Recycle Bin icon on the desktop (the Trash is in Explorer's sidebar).

## Settled

- **Tray icons stay separate (Windows 10 style):** network, volume,
  battery and the rest are individual icons, each opening its own page.
  Windows 11's single grouped Quick Settings button was considered and
  not wanted.
- **Tray overflow chevron:** left of the tray icons, as on Windows 10
  (it was on the right, next to the clock, in the Windows 11 look). The
  tray's "Direction" setting mirrors it.
- **Search and Task View buttons are optional:** both exist as applets
  (`./install.sh taskbarbuttons`, installed with the other applets) for
  users who want them, but the Windows Modern panel does not include
  them; the Windows key and Win+Tab cover both.
- **Window decoration:** Windows 10's square title bar, border and
  shadow, measured. Rounded corners were considered and not wanted.
- **Lock and login screens look the same in light and dark mode,** as on
  Windows (white text over the wallpaper); there is no light variant.
- **Start menu:** Karim's W10 launcher, drawn as Windows 10's Start. Its
  behaviour, applications list and search are the launcher's and are not
  redesigned here; only the surface, rail, tiles and Start button follow
  Windows 10. "Recently added" (newly installed apps) stays, with a
  setting to hide it; "Most used" and launch tracking do not. Tiles are
  the favourites, small, medium or large, never live and not grouped.
  Folders in the app list are not planned.

## Roadmap

| Status | Item | Notes |
|--------|------|-------|
| Done | Alt+Tab switcher | `plasma/windowswitcher/`, selected by both global themes. |
| Done | Windows shortcuts, cursor, everyday apps | `./install.sh shortcuts` / `apps`; Win10OS cursors (fetched from upstream, GPL-3.0). Win+X (power-user menu) is not mapped. |
| Done | OSD position, Cascadia Mono | KWin script for the OSD; Cascadia Mono via `./install.sh apps`. |
| Done | Dolphin status bar | Patched rpm (`scripts/fix-dolphin-statusbar.sh`); stock fixes itself from Dolphin 26.12. |
| Done | Window animations | KDE's defaults match Windows 11; "Everything" only turns off the corner-sliding Show Desktop effect, unless the user set it. |
| Done | Fonts | `./install.sh fonts`: Segoe UI or Selawik, Cascadia Mono. |
| Done | Snap Layouts | Drag-to-top layout bar (`plasma/kwinscripts/org.kde.windowsmodern.snaplayouts`). The maximize-button hover flyout is not possible with an Aurorae decoration. |
| Done | Prebuilt C++ plugins | Releases carry the tray and taskbar plugins per Fedora/Plasma/Qt version; a release checkout installs them without a compiler, anything else builds from source. |
| Done | KDE Store | Every component is its own store item; the global themes depend on them, so a Discover install brings the look. Published with `scripts/store/`. |
| Later | Quick Settings | Windows 11's hidden icons above toggles and a footer, replaced on the Windows 10 branch by Windows 10's overflow grid; the toggles come back in the Action Center. |
| Later | Notifications in the clock flyout | Windows 11 stacks notifications above the calendar. Needs the notification server's history model (the tray's page only sees notifications since it started); the bell next to the clock covers it meanwhile. |

## Windows 10 port

Each surface is ported from its Windows 11 look to Windows 10's. Until a
surface is ported it keeps the Windows 11 look of `main`.

| Status | Surface | Notes |
|--------|---------|-------|
| Done | Taskbar buttons (Icon Tasks) | Measured against a Windows 10 VM at 100%: 48 × 40 px flat tiles 1 px apart, 24 px icons, 2 px running bar (inset in the background, full on hover/focus), stacked groups, orange attention, green progress; square window previews with the red close button. |
| Done | Panel layout | 40 px, left-aligned, pinned browser / file manager / Store. |
| Done | Tooltip frame | Square corners (all Plasma tooltips). |
| Done | Start menu | Karim's W10 launcher, its behaviour unchanged, measured against a Windows 10 VM at 100%: 640 px flat menu against the taskbar; 48 px rail of line glyphs that opens on hover; the favourites as small, medium or large tiles. |
| Done | Clock | Measured against a Windows 10 VM at 100%: two-line Segoe UI 12 px taskbar clock, lit while hovered or open; Windows 10's flat 360 × 495 px flyout (time with seconds, long date, month / year / decade calendar) with a "Date and time settings" link where early Windows 10 had it (no agenda). |
| Done | Show Desktop | Windows 10's 5 px button: a 1 px line, the rest lit on hover, reaching the screen's edge; minimizes every window and restores them on the next click, as Windows 10 does (not Plasma's peek-like show-desktop mode). |
| Done | System tray bar | Measured: 22 px buttons 2 px apart with the icon theme's icons at their own 22 px (about Windows' 16 px of ink), lit like the clock; a 24 px chevron with Windows 10's 12 × 7 px glyph, opening the flat overflow grid (40 px cells, `#282828` / `#E4E4E4`, hovered cell lit). |
| To do | Tray flyouts | Windows 10's volume, network and battery flyouts, one at a time. |
| To do | Action Center | Windows 10's Action Center (notifications and the quick actions that left the chevron). |
| Done | Taskbar background | `#101010` dark, `#EEEEEE` light, measured. |
| Done | Transparency effects | The panel's opacity is the switch, as for Plasma's own applets (with KWin's Blur on); every Windows Modern popup follows it, the clock flyout, jump list and hidden icons included. The theme's `translucent/` files hold the measured tints (taskbar 85.5%, preview popup), generated by `scripts/theme/transparency.py`. |
| Done | Accent colour | Windows 10's `#0078D7` in both modes (Windows 11 had a lighter shade in dark mode, a darker one in light): colour schemes, Plasma themes, Kvantum. The lock screen keeps its own until it is ported. |
| Done | Window decoration | Measured: 1 px translucent border, 29 px caption (22 maximized), 46 × 29 buttons lit but for their first column, 10 px glyphs, close `#E81123` and an antialiased cross, Windows 10's shadow pixel for pixel, a 150 ms hover fade, Segoe UI 9 pt title. |
| Done | C++ window decoration | `kdecoration/`: the same title bar as a KDecoration3 plugin, so it follows each window's colour scheme and gets Windows 10's maximized details right. |
| Done | Alt+Tab | Measured against a Windows 10 VM at 100%: flat `#181818` backdrop at 85% centred above the taskbar, thumbnails as large as fit in the fewest rows (up to 30% of the screen's height; 2 windows 324 px, 4 in one row, 7 windows 240 px in rows of 3 and 4, 12 windows 156 px), the others sliding into place when one is closed, 24 px header (icon, 12 px title, close button red on hover), 2 px white frame on the selected window, grey frame on the hovered one. Dark in both modes, like Windows 10's. |
| To do | Notifications, lock screen | |

## How to judge a new idea

1. Would a Windows 10 user reach for it without thinking? If not, it probably
   doesn't belong.
2. Is it on the slop list? Then no.
3. Does KDE already provide the mechanism? Then theme or configure it rather
   than rebuild it.
4. Does it ship in both dark and light, and can it be uninstalled cleanly?
