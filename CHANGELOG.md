# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
the `Version` field shared by every component's metadata.

## [Unreleased]

### Changed

- Accent: Windows 10's `#0078D7` in both modes, for selection, focus,
  links and controls, in the colour schemes, Plasma themes and Kvantum,
  instead of Windows 11's light blue (dark) and dark blue (light).

- Switches: Windows 10's toggle (44 × 20 px, 2 px outline, 10 px knobs,
  a white knob on the accent), measured in both modes. Hover and press
  show on the knob only, which is all Plasma's switch theme allows.

- Text fields: Windows 10's text box, square with a 2 px border that
  darkens (light) or lightens (dark) on hover and turns the accent when
  focused, measured in both modes. A focused dark-mode field stays dark
  (Windows turns it white with black text; Plasma's text stays white).
  Their clear button is Windows 10's thin grey cross (Explorer's search
  box) instead of a backspace key.

- Apps (Kvantum): buttons, combo boxes and text fields are Windows 10's
  desktop controls, square with 1 px borders, measured: grey buttons that
  turn light blue with an accent border when hovered, a 2 px accent
  border on the default button, white text fields with an accent border
  when focused. The dark variant applies the same rules to dark colours
  (Windows 10 has no dark desktop controls). Text fields show no hover:
  Kvantum has no such state.

- Apps (Kvantum): check boxes, radio buttons, tabs, scroll bars, progress
  bars and menus are Windows 10's desktop ones, measured: 13 px check
  boxes and radios drawn from Windows' pixels; white selected tabs open
  into the page; always-shown 17 px scroll bars with arrow buttons
  (instead of thin overlay ones); green progress bars; opaque square
  menus with a grey border, flat white (light) or grey (dark) hover,
  inset separators and Windows' shadow to the right and below. Menu items
  are lit inside the menu's padding, submenus open against their menu,
  and checked menu items show Windows' bare check or dot; submenus show
  Windows' thin arrow; menu text is black (light), and disabled text is
  Windows' grey in both modes. Scroll arrows
  stay as they are at the end of a list. Check boxes show no pressed
  state: Kvantum has none.
- Apps (Kvantum): items in lists and Dolphin are Explorer's: hovered pale
  blue (light) or grey (dark); selected pale blue with a blue border and
  black text (light) or grey with a border (dark); grey when the view or
  window is not focused; rows no longer alternate in Details view and
  other lists. The rubber band stays visible over items, and
  text selected in fields is black on blue (light).
- Apps (Kvantum): Dolphin's back and forward buttons have no menu arrow
  again, like Explorer's (their menu still opens on a long press or a
  right-click); the view mode split button keeps its arrow.
- Apps (Kvantum): tree views (Dolphin's Folders panel) have Explorer's
  thin arrows, cyan when hovered, and no branch lines; keyboard focus shows
  Windows' dotted rectangle (there was none); a selected item's border is
  1 px, sharp at 175%.
- Apps (Kvantum) at fractional scales (175%): check marks, radio dots and
  every arrow and chevron are drawn as shapes following Windows' glyphs
  instead of copies of its 100% pixels, which blurred when scaled; button
  borders are 1 px, so they stay sharp too (the default button's accent
  border is 1 px instead of Windows' 2).
- Apps (Kvantum): toolbar buttons and menu bar items are Windows 10's,
  measured (Device Manager, Notepad): flat at rest, pale blue with a thin
  blue border when hovered, a shade deeper when held, open or checked
  (Dolphin's Preview); square, 1 px borders; menu bar items 20 px tall.
  Combo boxes and menu buttons show Windows' thin drop-down chevron
  instead of a filled triangle, and group boxes a thin grey frame with
  the title on its top line.
- Apps (Kvantum): column headers, sliders and number fields are Windows
  10's, measured in both modes: Explorer's headers (no fill, thin
  separators, blue-grey labels, a flat pale blue hover and its thin sort
  chevron); the trackbar's 4 px grey track and rectangular accent thumb
  (black hovered, grey pressed); and stacked black triangles in number
  fields, without Windows' button frames, which Kvantum cannot draw
  there.
- Apps (Kvantum): tooltips are Windows 10's, opaque and square with a
  grey border and shadow; Dolphin's back, forward and split buttons show
  their menu arrow again (Explorer's small chevron).
- Apps (Kvantum) are opaque, like Windows 10's: no see-through, blurred
  windows or Dolphin view. The Transparency setting
  (`./install.sh transparency`) now only changes the shell's blur and
  leaves apps alone.

- Start button: Windows 10's logo instead of Windows 11's, pixel-sharp at
  16 px in the taskbar's text colour, the light accent while hovered and
  the accent while held. The button fills the taskbar's thickness and is
  the screen's first 48 px, flush with its edge; hovered or open, all of
  it is lit (no margin), and pressing no longer shrinks the logo.

- Start menu: the applications list's rows light up and press as on
  Windows 10 (measured): hovered white 9.8% dark / 41% light, pressed
  20% / 41% with the icon and name shrunk a little; moving off a pressed
  row lets it go. They replace Plasma's list highlight.

- Icons: battery saver (Plasma's power saver profile) shows Windows 10's
  battery saver, a leaf beside the battery, at every level (plugged in,
  the charging battery stays, as on Windows). The tray's Wi-Fi is raised
  2 px, level with the other tray icons.

- Installer: the window decoration is in the menu (20) and in
  `./install.sh all`, after the global theme (which selects Aurorae).

- Start menu: a click on the open rail's empty part or on its buttons
  (or on a power menu row), or the wheel over it, no longer reaches the
  applications list underneath.

- Start menu: the rail's buttons and the power menu's rows show they
  are pressed, as on Windows 10 (lighter in dark mode, darker in light;
  a pressed menu row shrinks a little). Their hover in light mode is
  Windows 10's measured `#F4F4F4`. The taskbar's right-click menu shows
  a pressed row the same way.

- The clock flyout, the tray's popups and the taskbar's right-click
  menu close as Plasma's popups do, when another window or popup takes
  focus, so clicking another applet while one is open opens it (it used
  to only close the first). A click on an empty part of the taskbar no
  longer closes them.

- The taskbar's right-click menu has larger icons and text than Windows
  10's (22 px icons, 14 px text, from 16 and 12), easier to read.

- System tray: "Show when relevant" means what it says in Plasma again:
  an active item shows in the tray, a passive one behind the chevron
  ("Show only in popup" keeps it there). Before, only the defaults
  (input language, network, volume, battery, notifications, camera) and
  items needing attention left the chevron. Network, volume and a
  laptop's battery are still always shown.

- Windows 10 port: the icon theme carries Windows 10's shell glyphs
  (Segoe MDL2 Assets) under KDE's names: the tray's volume, microphone,
  network, Wi-Fi (bars over the faint full fan, as Windows 10),
  Bluetooth, battery, brightness, Night Light, clipboard, removable-
  device, update (its dot coloured by urgency, as Plasma's; Discover's
  restart-to-update too), VPN, display-configuration, Vaults and KDE
  Connect icons (notifications keep the bell), the monochrome
  message-type and emblem icons, media controls, arrows, refresh and
  pin, the common toolbar actions (edit, file, view, navigation, text,
  configure, help…), the devices Plasma's panels show (speakers,
  headphones, microphone, webcam, phone, printer, keyboard, mouse,
  drives…, as -symbolic only) and the logout screen's Sleep, Restart and
  Shut down, padded to KDE's icon margin so they match the size of
  other icons and on whole pixels (the battery drawn on the pixel grid
  in Windows 10's style). Every folder of the theme now serves icons up
  to 256 px, so Breeze's no longer win at large sizes. Made by
  `scripts/theme/mdl2-icons.py DIR…` from SVGs exported from a Windows
  copy, or extracted from its font file by `scripts/theme/mdl2-extract.py`.

- Plasma's own text (clock, calendar, jump lists, Start) follows System
  Settings > Text & Fonts like every app: `./install.sh fonts` no longer
  forces it to greyscale (and removes the rule an earlier install wrote),
  and the applets no longer force full hinting. Their text sits on whole
  pixels.

- Windows 10 port: the Start menu is Karim's W10 launcher, with its
  behaviour unchanged (applications list with recent additions, KRunner
  search, favourites with drag and drop), drawn as Windows 10's Start,
  measured against Windows 10 at 100%: a flat menu against the taskbar
  (`#1F1F1F` dark, `#E4E4E4` light, translucent with the panel), 640 px
  tall; a 48 px rail of line glyphs (account, Downloads, Home, Settings,
  Power, with Windows 10's power menu) that opens to 256 px with names
  when the pointer rests on it; no blue line over the open Start button;
  Windows 10's own glyphs (Segoe MDL2) as icons of the icon theme, under
  standard names, so the rail follows the chosen icon theme;
  the favourites as Windows 10's small, medium or large tiles. It
  replaces the two-column menu; its old settings are gone.

- Windows 10 port: Alt+Tab, measured against Windows 10 at 100%. Window
  thumbnails on a flat dark backdrop (`#181818` at 85%, no frame or
  corners), centred above the taskbar instead of on the screen; they are
  as large as fit in the fewest rows, like Windows (two windows 324 px
  tall on a 1080 px screen, four in one row, seven 240 px in rows of 3
  and 4, twelve 156 px in two rows of 6), with the fuller rows last.
  Closing a window from the switcher removes its thumbnail, fades its
  header, then slides the others into place at their size on Windows'
  decelerate curve, timed from a recording of Windows 10; the other
  thumbnails are never rebuilt, so nothing flashes. Each has a 24 px header (icon, 12 px
  title, a close button shown on hover that turns red under the
  pointer); the selected window gets a 2 px white frame, the hovered one
  a grey frame. Square thumbnail corners, so the software renderer shows
  them as the GPU does. Dark in light mode too, as on Windows 10.

- Windows 10 port: the system tray's taskbar buttons and hidden icons,
  measured against Windows 10 at 100%. Icons on 22 px buttons 2 px
  apart (at the icon theme's own 22 px, about as much ink as Windows'
  16 px glyphs), lit over the taskbar's height while hovered or open (no more
  blue mark under an open applet); a 24 px "Show hidden icons" button
  with Windows 10's thin chevron. The chevron opens Windows 10's flat
  grid of hidden icons (40 px cells, no names, tooltips instead),
  centred above it, instead of the Windows 11 Quick Settings flyout: its
  toggles return with the Action Center. The chevron is now left of the
  icons by default, as on Windows 10 (the "Direction" setting mirrors the
  tray, and its labels now say which side the chevron is on). Clicking the
  taskbar closes the grid or an open page.

- Windows 10 port, part 1: the taskbar, measured against Windows 10 at
  100%. Task buttons are 48 × 40 px flat tiles 1 px apart with 24 px
  icons, on a `#101010` / `#EEEEEE` taskbar; a running app has a 2 px blue bar that
  is inset while the app is in the background and stretches to the
  whole button when it is active or hovered (hover lights tile and bar);
  an app with several windows looks like a stack of buttons (a darker
  back button behind a seam); an app asking for attention turns orange;
  progress fills the button in green. Icons keep a size icon themes
  draw (24 px on a 40–53 px taskbar), so they stay sharp. Window
  previews: Windows 10's borderless grey popup, 192 × 108 px thumbnails
  shaped like the window, the active window's card lit, the whole card
  clickable, the 32 px red close button flush in its corner, no shadow
  on the taskbar; all tooltips have square corners. A group's previews
  no longer show a stray scroll bar or an unclickable strip below the
  cards.
  The panel layout is 40 px tall and starts at the left edge, pinned
  with the browser, the file manager and Discover.
- Windows 10 port, part 2: the window decoration, measured against
  Windows 10 at 100%. A 1 px translucent border and a 29 px caption
  (black or `#2B2B2B` inactive in dark mode, white in light mode);
  46 × 29 px buttons lit all but their first column on hover (close
  `#E81123`), with Windows 10's 10 px glyphs on whole pixels; the app
  icon and title where Windows 10 puts them; a 22 px caption with the
  close button reaching the screen's corner when maximized, so the
  pointer pushed into the top-right corner closes; Windows 10's soft
  window shadow, measured pixel by pixel; the close cross antialiased
  as on Windows 10; button hover fades in and out. Window titles use
  Segoe UI 9 pt, as on Windows 10 (applies at next login; a font you
  chose yourself is kept).
- Windows 10 port, part 3: the clock and Show desktop, measured against
  Windows 10 at 100%. The taskbar clock is Windows 10's two lines of
  12 px text, lit while hovered or open, with the long date as its
  tooltip. Its flyout is Windows 10's: flat and square against the
  taskbar, the time with seconds and the long date over a month, year
  or decade calendar (today filled blue and semibold, the selected day ringed), and
  a "Date and time settings" link at the bottom left; paging slides the
  grid up or down under the day names, as on Windows 10. It has Windows
  10's thin translucent border, and always opens on this month. Its text and the clock's are sharp and
  greyscale: `./install.sh fonts` now makes Plasma's shell text greyscale
  even when apps use sub-pixel smoothing, as Windows 10 does. The
  agenda, event dots, week numbers and the settings the clock no longer follows are
  gone: popup width, date beside the time, seconds only in the tooltip
  (the tooltip shows the date), bold text, pinning the popup open and
  the wheel changing time zone.
  Show desktop is Windows 10's 5 px button (a line, lit beside it on
  hover), the screen's last 5 px whatever margin the panel keeps, and
  now minimizes every window; the next click restores
  exactly those, and once a window is back on screen the next click
  minimizes again. It no longer uses Plasma's show-desktop mode, where
  activating one window brought them all back.
- A taskbar button's right-click menu is Windows 10's jump list: a flat
  panel against the taskbar with the app's places, recent files and
  actions under grey headings, then the app, pin / unpin and close.
  Plasma's entries (media controls, More, virtual desktops, activities)
  stay, above them; submenus open beside it in the same style. An app's
  actions without an icon show the app's.

### Added

- Windows 10's transparency effects, measured: with KWin's Blur effect on
  (Windows 10's "Transparency effects" switch), the taskbar is see-through
  (85.5%) and the window preview popup too; with Blur off both are
  opaque. The new Windows Modern panel is set to Translucent so it follows
  the switch. The jump list's and clock flyout's border is now Windows
  10's measured `#565656` at 50%.
- Every Windows Modern popup follows the panel's opacity, as Plasma's own
  applets do: the clock flyout, the tray's flyouts (now the clock's
  surface, as on Windows 10, rather than the theme's popup frame), the
  jump list, the hidden icons' grid, the window previews and the Start menu ("Follow the panel", its new
  default) are translucent with a translucent panel (and Blur on), opaque
  with an opaque one. Hover colours are white overlays, so they stay
  see-through.

- A C++ window decoration (`./install.sh decoration`), drawn like the
  Windows 10 Aurorae theme, whose title bar follows each window's colour
  scheme (an app's own, or a window rule's). Maximized, its buttons are
  lit over 21 rows and drawn where Windows 10 draws them while the
  screen's corner pixels still hit Close and the window menu; hover fades
  in over 150 ms and out over 200 ms; a window that can only minimize or
  only maximize shows the other button disabled, as on Windows.
- The colour schemes' title bar colours are Windows 10's (black /
  `#2B2B2B` inactive in dark mode, white in light mode), for Aurorae and
  other decorations.
- The C++ decoration's title bar takes each window's background colour
  (its palette's `Window` colour) instead of the scheme's fixed title bar
  colour, so it runs on into the window again; inactive titles grey as on
  Windows 10.

### Fixed

- Light theme: selected items in System Settings and other Kirigami apps
  had white text on Kvantum's light grey selection. The colour scheme's
  selection text is now black, as Kvantum already gives widget apps.

- Number fields in System Settings and other Kirigami apps (Kvantum): the
  number was cut off above and below and touched the left border.

- Menus: the monochrome icons common in menus (lock, sign out, new,
  open, close, preview, about, mail, shortcuts…) are Windows 10's glyphs,
  like the rest; the icon packs' drawings each had their own size and
  position, so rows looked uneven.

- App menus (Kvantum): no empty space before the text when "Show icons
  in menus" is off; check marks and icons share one column, as in
  Windows 10, and icons are centred on their text's capitals (they sat
  a pixel or more above the text).

- Blur at 125–175% in apps: Windows Modern now builds its own copy of
  Kvantum's widget style (`windowsmodern`, `./install.sh kvantumstyle`,
  part of `all`), patched to draw frames in whole screen pixels. 1 px
  borders were 1 screen pixel on one side and 2 on the other, depending
  on where a widget sat, and disabled buttons, focus dots and tabs were
  smoothed; they are now even and sharp. The stock Kvantum stays
  installed and untouched.

- Blurry glyph icons: Windows 10's glyphs in the icon theme have a 16 px
  version, the glyph's em the whole icon, for menus and other small icons
  (the 22 px icon scaled down blurred every stroke). Back, Forward and
  Power were drawn half a pixel off the grid and are moved onto it.

- Window decoration (C++): no see-through strip under the title bar while
  a window maximizes. The title bar switched to its 22 px maximized form
  at once, but KWin keeps the old 30 px top border until the app has
  redrawn at its new size; the decoration now follows the borders KWin
  shows. Its shadow changes at the same moment, so restoring a window no
  longer draws it shifted for a frame, then with a fading grey title bar.
- Calendar: scrolling on a touchpad turns a page per mouse wheel notch's
  worth of scrolling, instead of one per scroll event (a swipe skipped a
  year).
- Taskbar: an app's progress fill is as long as its running bar, inset
  while the window is in the background, as the bar is.
- Start button at fractional scales (125%, 175%...): the logo is drawn
  from its shape on the device's pixels, sharp, instead of the 100%
  pixel art scaled into blurred bands.
- Window decoration (C++) at fractional scales (125%, 175%...): the
  caption buttons' glyphs are drawn on whole device pixels, with even
  lines (1 px up to 150%, then 2 px) and a smooth close cross, instead of
  lines one pixel here and two there and a blocky cross. Sizes and
  positions are snapped to the device's pixels, and the border is one
  device pixel thin. 100% is unchanged, pixel for pixel.
- Taskbar: app icons are centred on their buttons; they sat 1 px to the
  right (Qt rounded the half pixel left by the gap between buttons).
- Show desktop: hovering and clicking work again in a panel thicker
  than 42 px (the applet was 1 px wide, and the panel handed the events
  in its end margin to a pixel beside it).

- Taskbar: right-clicking another button while a jump list is open opens
  that button's list instead of closing it at once (seen on a virtual
  desktop other than the apps').
- Right-clicking a taskbar button works again after switching to
  another task manager and back (nothing opened until Plasma restarted).
- Taskbar icons no longer shift by a pixel when an app opens or closes
  (with six apps open, one button was 1 px narrower and the icons after
  it moved).
- The taskbar no longer goes blank (an empty grey strip) after hovering
  a task: the preview popup's grey background and card highlight were
  sometimes put in the panel's window instead of the popup's.

## [1.2.5] - 2026-12-01

### Fixed

- Taskbar window previews, measured against Windows 11 at 100%: the
  hovered card is lit right up to the popup's edge and rounded corners
  instead of a box inside the popup with a ring of popup background
  around it; the highlight is subtler (4% instead of 10%); every
  thumbnail has 9 px around it on all sides; the thumbnail starts 38 px
  below the popup's edge.
- Installer: a git checkout sitting on a release tag but with local
  changes to the applets installed the release's prebuilt plugins
  instead of building the changes.

## [1.2.4] - 2026-11-26

### Fixed

- Icons: the panel's Wi-Fi icon now uses the same drawing as the Wi-Fi
  list, one per signal level. While not connected it is the list's unlit
  icon; 1.2.3's version (faint arcs, bright dot) is gone.

## [1.2.3] - 2026-11-26

### Fixed

- Icons: the panel's Wi-Fi icon while not connected was a dark,
  differently drawn icon from another set. It is now our Wi-Fi drawing
  with the arcs unlit.

## [1.2.2] - 2026-11-25

### Fixed

- Icons: a Bluetooth tethering connection in the Wi-Fi list showed
  Breeze's thin-arc icon; it now has our own, matching the other rows.
- The splash screen showed at login despite the theme turning it off.
  Applying a global theme always re-enables it, so the installer now
  switches the splash engine off afterwards.
- Login screen: the patched greeter is built from Plasma Login Manager
  6.8.3 (was 6.8.2).

## [1.2.1] - 2026-11-23

### Fixed

- Debian and Ubuntu: the System Tray and taskbar plugins were installed
  to `/usr/lib64/qt6/plugins`, a folder Plasma does not read there, so
  they did not load (#26). The installer, uninstaller and health checks
  now ask Qt for its plugin folder (`/usr/lib/<arch>-linux-gnu/qt6/plugins`
  on Debian), with Plasma's own applet folder as the fallback.

## [1.2.0] - 2026-11-18

### Added

- Settings backups (#7): `./install.sh` saves the Plasma settings it may
  change before every run; `./uninstall.sh --list-backups` and
  `--restore [ID]` put them back, and `./uninstall.sh all` offers the
  settings from before Windows Modern. A restore saves the current state
  first, so it can be undone.
- README: which Plasma version each part needs (developed on 6.8; most
  parts run on 6.6 or 6.7), and `docs/UPSTREAM.md`: where each forked
  component comes from, what we changed, how to sync with upstream (#9).
- README screenshots retaken on Plasma 6.8 after a fresh install (dark
  and light), with new ones of the window previews and the calendar.
- Clock flyout: clicking the calendar's "Month Year" title zooms out to
  the months of the year, and again to a decade of years, as on
  Windows 11; picking one zooms back in. The arrows and the mouse wheel
  page by month, year or decade. Like Windows, the flyout always opens
  on today's month.
- Clock flyout: clicking a date picks it (an accent ring, as on Windows 11)
  and lists that day's events under the calendar: public holidays out of
  the box (your locale's region; the Holidays plugin is now on by
  default) and your KDE calendars if you enable them in the clock's
  settings, like Windows 10's agenda. Day cells are circles in every
  state (hover, press, picked, today), as are the month and year tiles,
  and picking a day with up to one event does not move the calendar.
- Optional Windows 11 taskbar Search box and Task View button
  (`org.kde.windowsmodern.search`, `org.kde.windowsmodern.taskview`).
  The search box opens the Start menu ready to type, like the Windows
  key (a "Search icon only" setting turns it into an icon, as on
  Windows); Task View opens KWin's Overview, like Win+Tab. They are installed with
  the other applets (`./install.sh taskbarbuttons`) but not put on the panel:
  add them from Add Widgets.
- `./install.sh transparency off|on`, Windows' "Transparency effects"
  switch: off makes Dolphin and other Kvantum apps solid and turns off
  KWin's blur, so Plasma's popups use the theme's solid variant (#10).
  The choice survives reinstalling the theme; "on" restores your previous
  blur setting.

### Changed

- New installs pin the file manager, the browser and Discover to the
  taskbar, like Windows 11's File Explorer, Edge and Store; the taskbar
  used to start with no pinned apps at all.
- Clock flyout: today's circle uses your accent colour (System Settings →
  Colors) with black or white text, whichever reads better (black on
  Windows' light blue in dark mode, as on Windows).
- Taskbar: a hovered app's icon is no longer lightened; the hover tile
  alone shows it, as on Windows 11.
- Taskbar window preview: the preview under the pointer lights up as a
  whole card, title included, as on Windows 11, instead of a box around
  the thumbnail only. Each card takes its window's shape (one height, up
  to 16:9 wide), so a narrow window's preview is no longer letterboxed in
  a wide card, and the highlight has the same padding on all four sides
  (the title and thumbnail used to touch its edges).
- Start button: hovering it (and while the Start menu is open) shows the
  taskbar's hover tile, and the logo is no longer lightened, as on
  Windows 11.

### Fixed

- `./install.sh systray` now also replaces the stock system tray in
  panels you already have (made while the build failed, or before Windows
  Modern); before, a later successful install changed nothing on screen.
  The tray keeps its place and settings (#4).
- Uninstall no longer reports the tray or taskbar as removed when a step
  that needs root failed (for example a cancelled password dialog).
- Start menu: the first pinned app no longer looks selected every time
  the menu opens; nothing is highlighted until you hover or use the arrow
  keys, as on Windows.
- Screen readers: the Start menu's "All apps" and "Back" are buttons
  (they were plain labels and could not be pressed), and calendar days
  can be picked through accessibility, like the month and year tiles.
- Panel layout: on a new install the Show desktop sliver sat between the
  tray and the clock instead of at the screen's right edge.
- The lock screen now uses the theme's wallpaper on a new install; it
  kept the distribution's default picture (only the desktop wallpaper was
  set). Uninstalling the themes resets it.
- Firefox window buttons (`app-decorations/firefox`): invisible with a
  light Firefox theme (white glyphs on a light title bar). Light themes get
  black glyphs; the close button keeps a white cross on red, and the
  restore icon no longer has a filled square (PR #3).
- Plasma style: with an adaptive or translucent panel (Plasma's default),
  the taskbar had no background of its own, only the wallpaper with a
  slight tint: both panel-background files had been invalid XML since
  June (a duplicated attribute on the shadow pieces). They load again; in
  light mode the translucent panel was hard-coded dark grey and now uses
  the light colour scheme. Opaque panels were not affected.
- Clock flyout: the large clock's seconds did not tick (it showed :00 and
  changed once a minute); a picked date was invisible in dark mode; event
  dots appeared only if events were already loaded, and their tooltip was
  empty.
- Taskbar: hovering an open but inactive app showed the blue "active"
  bar, so it looked active; hovering a pinned app showed no tile. Each
  state now has its own hover (tile plus its own bar), as on Windows 11,
  and the bars sit inside the tile with a small gap.
- Taskbar on a top, left or right panel: bars sat on the wrong edge or on
  the tile's border, and the active app had no bar on a top panel. Those
  frames are now generated from the bottom ones
  (`scripts/theme/tasks-frames.py`); `verify-all.sh` checks they match.
- Text in Plasma had blue and orange fringes, most visible on dim text
  such as a search field's "Search..." placeholder. Fedora's KDE edition
  turns on RGB sub-pixel smoothing, and Qt Quick's text renderer does its
  own regardless of fontconfig. `./install.sh fonts` now sets greyscale
  smoothing, as Windows 11's UI uses (fontconfig, and
  `QSG_DISTANCEFIELD_ANTIALIASING=gray` for the Plasma session), unless you
  chose a sub-pixel layout; `./uninstall.sh fonts` removes both.
- Plasma style, dark: list hover and selection, text fields, scrollbar
  handles, frames, separators and keyboard-focus highlights were invisible
  (#24). 191 shapes in 10 files painted the dark background's own colour
  (#2C2C2C) where the light variant follows the colour scheme; they follow
  it in dark too now.
- Plasma style: hovering a text field drew a light-blue line along its
  bottom and darkened it. Like Windows 11, hover now only tints the field
  slightly; the accent line belongs to the focused field.
- Lock screen: Enter sometimes did nothing, leaving the typed password in
  the field. The field was shown whenever something was typed, but Enter
  was only accepted after the mouse had woken the screen and while the
  pointer stayed on it, and for 3 s after a wrong password. Enter now works
  whenever the field is shown; typing wakes the screen like the mouse; a
  wrong password is cleared and PAM asked again at once; and the password
  check is retried every second, since kscreenlocker drops the first
  requests while its PAM worker starts ("Worker not ready yet"), as stock
  Plasma does. "Unlocking failed" is announced to screen readers.
- A panel created without the custom applets (e.g. a KDE Store install,
  which cannot ship the C++ tray) got no system tray at all: the layout's
  "fall back to the stock widget" checks never fired, because
  `addWidget()` returns an error placeholder instead of nothing. The
  fallback is now chosen up front from the installed widgets (PR #22).
- Taskbar: hovering an app took keyboard focus from the window you were
  typing in (#14). Its window preview was a plain Wayland window, so KWin
  activated it; it now tells KWin it is a tooltip that takes no focus, as
  Plasma's own tooltips do. Hovering also no longer moves QML focus unless
  you navigate the taskbar with the keyboard. Tested live
  (`tests/icontasks/e2e.py focus`: KWin's active window and typed text).
- Win+1…9 (open the Nth taskbar app), Ctrl+Win+PgUp/PgDn and
  Ctrl+Shift+Win+PgUp/PgDn did nothing on Plasma 6.8, which moved them
  from plasmashell into the task manager; the fork now registers them as
  stock 6.8 does. Needs `kglobalaccel` development files to build.
- Taskbar tooltips: Chrome/Chromium's logo covered every window preview
  once a tab had played audio (an idle media player with an empty title
  matched every window). From the lofcz fork.
- Start button: the logo follows the taskbar icons' size, so it no longer
  looks too small on panels between 36 and 47 px (PR #20 raised it).
- The applets' root install step gets its paths as arguments, so a
  quote, `$` or backtick in the checkout path cannot change what runs as
  root (from PR #1).
- `./install.sh` said "Done." when the System Tray or Icon Tasks build
  failed; it now lists the failed components and exits non-zero.
- Debian/Ubuntu build dependencies named packages that do not exist
  (`plasma-activities-dev`, `libdbusmenu-qt6-dev`); they are
  `libplasmaactivities-dev` and `libplasmaactivitiesstats-dev` (from the
  michael-ruta fork). The unused `systemtray/install.sh` is gone.
- Taskbar on a top or side panel: hovered, focused and attention task
  buttons had no background fill. `tasks.svg` named the xlink namespace
  `ns3`, which Qt's SVG renderer ignores (found through PR #23).
- Boot greeter: `./install.sh greeter` failed with a CMake error after a
  clone without `--recursive` or GitHub's "Download ZIP" (#15): the login
  manager submodule was empty. A git checkout now fetches it, anything else
  explains what to download; a stale submodule is reported. The release
  bundle now includes the login manager source, so it can build the
  greeter.
- After a restart, Alt+Tab could fall back to Breeze: an interrupted
  `tests/windowswitcher/e2e.py` left a test copy of the switcher selected,
  and its cleanup removed the copy. The test now restores the real
  switcher in that case, and `verify-all.sh --installed` warns when the
  installed Windows Modern switcher is not the one KWin uses.

## [1.1.2] - 2026-11-12

### Changed

- Tray flyout: the hidden tray icons above Quick Settings are drawn as
  plain launchers (centered icon over its name, a background only on
  hover), so they no longer look like the Quick Settings toggles below.

### Fixed

- No splash screen at login, as the global themes intend: they set the
  splash theme to "none", which Plasma does not know; it is "None".
- Tray flyout: two-line names (e.g. "Display Configuration") spilled
  below the card's hover background; icon size and margins now fit two
  lines. The pages' Back button has an accessible name.
- Log out (Start menu, or anywhere else) did nothing: the lock screen's
  shell overlay symlinked Plasma's logout screen, which Plasma now refuses
  to load from outside the package. The overlay copies it instead, and
  `verify-all.sh --installed` checks the copy is current.
- Login screen: showed Breeze icons, as the greeter's user cannot read the
  icon pack in your home. `install-greeter-live.sh` now installs the pack
  to `/usr/share/icons` and sets it as the greeter's icon theme; the
  greeter uninstall removes both. It also gives the greeter the Windows
  Modern Dark colors (it had Plasma's light default, so the wallpaper
  showed its light picture under a dark desktop); uninstall puts the
  greeter's original settings back. Neither script stops `plasmalogin` any
  more (that would end the running session).

## [1.1.1] - 2026-11-12

### Added

- KDE Store: the color schemes, icons, window decorations and Plasma styles
  (dark and light), the clock, Show desktop and Alt+Tab are now their own
  store items, and the global themes depend on them. Installing a global
  theme from Discover now also installs its look, the Win10OS cursors and
  the Start menu, clock, Show desktop and Alt+Tab widgets (the tray,
  taskbar and the rest still come from `./install.sh`).
- `scripts/store/`: publishing to the KDE Store from the command line
  (`store-publish.py`, driving a Firefox with its own profile, since the
  store has no upload API), clean listing screenshots taken on a temporary
  virtual desktop (`capture.py`), and the global themes' dependencies
  written from the product list (`set-dependencies.py`).

### Fixed

- The color schemes zip unpacked into `color-schemes/color-schemes/` when
  installed from the store, where Plasma does not look: its `.colors` files
  now sit at the top of the zip.

## [1.1.0] - 2026-11-11

### Added

- Quick Settings footer, as in Windows 11: battery level on the left
  (laptops; opens the battery page) and a Settings gear on the right
  (right-click for display, sound, network, power and notification
  settings).
- Prebuilt System Tray and Icon Tasks plugins: CI builds them for each
  supported Fedora and attaches them to releases, keyed by distro, Plasma
  and Qt version. Installing from a release checkout downloads the
  matching build (checksum-verified) and skips the compiler and -devel
  packages; any other checkout, or a system without a match, builds from
  source as before.
- Snap Layouts, as in Windows 11: drag a window towards the top edge, and
  a bar with six layouts (50/50, 66/33, thirds, half + quarters, four
  quarters, 25/50/25) appears at the top centre; hovering a cell outlines
  the target area, dropping snaps the window there (KWin script, with
  `./install.sh shortcuts`).
- `./install.sh shortcuts`: Windows keyboard shortcuts. Win+Up/Down
  maximize, restore, minimize and snap to quarters as on Windows 11 (new
  KWin script), Win+Tab opens Task View, Win+R Run, Win+A Quick Settings,
  Win+N notifications, Win+M / Win+Home minimize all / others, Win+PrtSc
  saves a full screenshot silently, Alt+PrtSc captures the active window.
  Previous keys are backed up; `./uninstall.sh shortcuts` restores them.
- `./install.sh apps`: Haruna (default video player), KWrite, Mission
  Center (Flathub, per user) on Ctrl+Shift+Esc, and Snipping Tool
  behaviour for Spectacle (capture on release, copy, save), and an Up
  button in Dolphin's toolbar as in File Explorer.
- `./install.sh fonts`: Cascadia Mono (Windows 11's monospace font) as the
  fixed-width font, and, when Segoe UI is not installed, Microsoft's open
  Selawik standing in for it (downloaded, checksum-pinned, aliased so
  "Segoe UI" resolves to it). Fonts change only if still distro defaults.
- `./install.sh deps`: Kvantum, Flatpak and the C++ applets' build
  dependencies, so "Everything" works on a fresh machine.
- "Everything" now also installs dependencies, shortcuts and apps.
- `tests/shortcuts/e2e.py` presses every new shortcut in the live session
  and checks the result.
- **Windows 11-style Alt+Tab switcher** (`./install.sh alttab`, included in
  `all`): aspect-correct previews in centered rows, icon + title headers,
  close on hover, rounded focus ring, keyboard navigation across rows. Both
  global themes select it. Comes with a mock-KWin preview tool, QML tests,
  and an end-to-end test that drives a real Alt+Tab in the running KWin.
- `PRODUCT.md`: the product brief — vision, scope, and what is deliberately
  left out.
- CI (GitHub Actions): the repository health check plus a build-and-link check
  of both C++ applets against Fedora's Plasma.
- `scripts/ci-build.sh`, `CONTRIBUTING.md`, `.editorconfig`, `.shellcheckrc`.

### Changed

- Tray flyout: Bluetooth and Brightness & Color (already in Quick
  Settings below), Weather, Vaults and the X11 video bridge no longer sit
  behind the chevron. Pin one, set it to "Always hidden", or let it need
  attention and it shows again. The card grid fits without scrolling.
- Taskbar: no speaker badge on the icons of apps playing audio, as on
  Windows (mute from the tray's volume page). The option stays in the
  taskbar's settings.
- Cursor: the Win10OS cursors (GPL-3.0, Windows 10 style), fetched from
  upstream at a pinned commit by `./install.sh themes` / `lookfeel` when
  not already installed, replace Breeze Light in both global themes.
- "Everything" turns off KWin's Show Desktop effect that slides all windows
  to the screen corners (Windows doesn't), unless you set it yourself.
- Volume, brightness and keyboard-layout pop-ups appear bottom-centre just
  above the taskbar, as on Windows 11, instead of two-thirds down the
  screen (KWin script, installed with `./install.sh shortcuts`).
- Tooltips wait half a second before appearing, like Windows, instead of
  flashing up under every button the pointer crosses.
- Dark theme: selected items in file lists and sidebars (Dolphin, System
  Settings, file dialogs) are a light accent tint with white text, as in
  Windows 11 Explorer, instead of a solid light-blue bar whose white text
  was hard to read.
- Keyboard layouts are labelled by language in the tray, as on Windows
  (`ENG`, `CES`, `DEU` instead of `us`, `cz`, `de`), from XKB's own data so
  every language works. `./install.sh layout` sets it; your own labels are
  kept, and two layouts of one language keep their codes.
  The label uses the clock's text size (the stock widget scaled it to
  the icon cell, larger than the clock on a 48 px panel).
- System tray: the last icons before the clock are always input language,
  network, volume, battery, in that order, as on Windows 11. Other icons
  (apps, Bluetooth, clipboard...) come before them.
- System tray: like Windows 11, only input language, network, volume,
  battery, notifications and the camera-in-use indicator show by default.
  Everything else (apps, Bluetooth, clipboard, brightness...) waits behind
  the chevron until it needs attention or you pin it ("Always shown" in
  the tray settings).
- The Icon Tasks applet is no longer packaged for the KDE Store; like the
  System Tray it is a compiled plugin and ships only in the GitHub bundle.
- The global themes no longer reference Plasma 5's Breeze window and desktop
  switchers, which Plasma 6 no longer ships.
- `verify-all.sh` checks both theme variants, all five applets, layout drift,
  metadata, and shell scripts. `--installed` adds checks of the installed C++
  plugins; Icon Tasks has a new `verify.sh`.
- The System Tray `metadata.json` now declares its `KPlugin.Id`.

### Fixed

- Start menu search: results appearing under a resting pointer took the
  selection, so Enter ran whatever was under the mouse instead of the best
  match. The pointer now selects a result only once it actually moves.
  Result rows are also exposed to screen readers (name, selected).
- Quick Settings flyout: scrolling over the overflow cards (e.g. with a
  touchpad over "Brightness & Color") changed the brightness or volume.
  The wheel now scrolls the card grid and never reaches the applet's icon.
- "Recent Files" in Dolphin's Places panel drew a dark-gray line-art
  document that clashed with the yellow folder icons around it. The pack's
  `document-open-recent` is now a full-colour white document with a blue
  clock badge, in the style of the rest of the Places icons (the actions
  and places variants are identical, since Qt resolves the name to
  `actions/` first).
- Dolphin's status bar: the capacity bar and the "228 GiB free" text were
  squashed to a sliver with our Kvantum style (upstream bug 483172 —
  negative margins in `StatusBarSpaceInfo`). Fedora's dolphin is now
  locally rebuilt with the upstream fix (`scripts/fix-dolphin-statusbar.sh`,
  release tag `.wm1`); the next `dnf upgrade` replaces it — from Dolphin
  26.12 the stock package contains the fix, so nothing needs re-running.
- Installer conditions written as `cmd | grep -q` could come out false
  under `pipefail` when `cmd` printed a lot (`commit-icons.sh` skipped
  re-enabling tracking of the icon pack); all now read the output first.
- System tray: network, volume and (on laptops) battery always show, as on
  Windows. The battery disappeared behind the chevron when the laptop was
  full and on the charger, because Plasma marks it passive then.
- Login screen: builds and runs again on Plasma 6.8. Plasma Login Manager
  is pinned to 6.8.2 (the 6.6 build needed a libPlasmaQuick that Plasma
  6.8 no longer ships), the patch is rebased, and the theme follows 6.8's
  greeter interface (event filter, session selection, security-key
  messages). `--test` now loads your own copy of the theme.
- Login screen: live network and battery icons (the network icon was
  fixed), the date in your language, and the inert accessibility button
  is now an on-screen keyboard toggle, shown when one is available.
- Greeter uninstall could put back an outdated login greeter: it restored
  the `.orig` backup even when a package update had already replaced the
  patched greeter, and even when the backup needed libraries a Plasma
  update had removed (it would no longer start). It now does nothing when
  the greeter is the distro's own file, never restores a backup that
  doesn't link, and the installer refreshes the backup after updates.
- Lock screen: the network, volume and battery icons show the real state
  (signal strength, mute and level, charge and charging) instead of fixed
  "full" icons; the battery icon hides on machines without one.
- Lock screen: the date follows your language ("středa 11. listopadu"),
  the time is centred over it, and media controls appear again (a wrong
  config name had switched them off for good).
- Dark theme: the mouse cursor theme it set did not exist, so the cursor
  fell back (for GTK apps too). Both themes now use an installed cursor
  theme (now Win10OS, see Changed).
- `./install.sh themes` run on its own now applies the dark Plasma theme;
  it asked for a theme named `Windows-modern`, which does not exist.
- Clock: time and date now share the normal UI font size, as on Windows
  (the time used to grow with the panel and the date was shrunk to 65 %),
  and the date shows the full year (`11.11.2026`). The clock cell now
  sizes to its text; a longer date used to overflow a square cell. The
  "Compact padding" setting is gone with the old sizing.
- Switches: no more white (dark theme) or black (light theme) rim on the
  left of a switched-on switch. The off state now looks like Windows 11
  (grey outline, grey knob). Both SVGs are generated by
  `scripts/gen-switch-svg.py` and checked by `tests/theme/check-switch.py`.
- Show Desktop: the second click restores the windows again. It now uses
  KWin's show-desktop mode (the same state as Win+D) instead of minimizing
  windows one by one, which lost track of them mid-way.
- Start menu: each keystroke in the search field ran the search twice (a
  duplicate change signal) and logged a warning.
- Start menu: the Start button is exposed to screen readers and other
  accessibility tools (it was missing from the accessibility tree).
- Installing a C++ applet no longer stops Plasma Shell before asking for
  the password; cancelling the prompt used to leave the desktop without a
  shell. The plugin is installed as a new file, so the running shell is not
  disturbed, and any later failure restarts the shell.
- The C++ applets no longer set `KPlugin.Id` in their embedded metadata
  (KF6 derives it from the file name and warns about an explicit one).
- Icon Tasks: the task right-click handler matches upstream Plasma 6.8
  (no exclusive-grab gesture policy).
- Installing several applets at once (`./install.sh applets` or `all`) no
  longer leaves the desktop without Plasma Shell: the C++ applet installers
  stop it, and the final restart now also starts a stopped shell.
- System tray: the Quick Settings flyout fits its content instead of
  showing an empty band above the toggles, and the hidden-icon tiles line
  up with the toggles.
- Digital Clock: the flyout's date line uses the locale's own long date
  without the year ("středa 11. listopadu", not "středa, listopadu 11").
- Icon Tasks: the window-preview tooltip no longer logs layout warnings
  every time it opens.
- KWin settings applied by the installer (Alt+Tab switcher, border size,
  per-monitor Alt+Tab) now take effect immediately. The reload request was
  sent as a D-Bus signal, which KWin ignores, so they only applied after
  logging out.
- **Icon Tasks builds and loads on Plasma 6.8.** libplasma 6.8 dropped
  `PlasmaQuick::SharedQmlEngine` and bumped its sonames; the tooltip now loads
  its default content with a plain `QQmlComponent`.
- Uninstalling Icon Tasks no longer deletes the distro's stock icons-only task
  manager. Installing moves it aside to `/var/lib/windows-modern/backup/` and
  uninstalling restores it.
- System Tray: no crash when a plugin is unregistered twice, no duplicate or
  leaked tray entries when a status-notifier service registers twice, no
  dangling pointer when a tray icon disappears while its menu is being fetched,
  and themed tray icons no longer revert after an icon-theme-path change.
- Icon Tasks: no crash while the tooltip is still loading, and hovering no
  longer creates a tooltip window just to hide it.
- Digital Clock: time-zone offsets such as −7:30 now read "7:30 earlier"
  instead of "8:-30 earlier".
- Start Menu: right-clicking a search result always resolves the right app,
  even after the app list is re-sorted or apps are installed/removed, and app
  actions are triggered on the correct row.
- The session lock screen is built in a staging directory and swapped in
  atomically; a failed install can no longer leave a broken shell overlay.
  Old overlay backups are capped at two.
- The release bundle now contains `scripts/` (installing from a downloaded
  release previously failed immediately) and is built from the committed tree,
  so local build output is never shipped.
- Stale artifacts in `dist/` are no longer uploaded with a new release, and
  `package.sh` fails if component versions disagree with the release version.
- The panel layout scripts no longer contain a dead "fallback" that re-added
  the same task-manager ID.
- `verify-all.sh` now exits non-zero when a check fails (it previously always
  passed, so the release gate never fired).

### Security

- The boot greeter is no longer built as root: `install-greeter-live.sh`
  builds as the invoking user and only copies the finished binary into `/usr`.
  It refuses to overwrite a greeter binary that carries file capabilities and
  keeps its SELinux label.
- `install-greeter.sh` stashes local changes in the PLM submodule instead of
  running `git reset --hard`.
- `update-plm.sh` only accepts upstream release branches and tags, refuses to
  run on a dirty submodule, prints the resolved commit, and always reverts its
  patches.
- The System Tray installer no longer runs root scripts from `/tmp`.

## [1.0.0]

Initial release.
