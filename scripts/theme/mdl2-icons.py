#!/usr/bin/env python3
"""Windows 10's shell glyphs (Segoe MDL2 Assets) as icons of our icon theme.

Windows 10 draws its shell's glyphs (the tray, Start's rail and power
menu…) from the Segoe MDL2 Assets font. Exported one SVG per code point
(named like uniE7E8_SegoeMDL2Assets.svg, with fill="currentColor"), this
writes them into icons/windows-modern/ under freedesktop names, as KDE's
monochrome icons: the colour comes from the current colour scheme
(ColorScheme-Text), so Plasma draws them white or black with the theme and
any applet or app asking for the name gets Windows 10's glyph.

A font glyph fills its whole em box; KDE's icons keep a margin (Breeze
draws 16 px in a 22 px icon). The em is padded to match, so the glyphs
sit at the same size as the theme's other icons: a 22 px icon holds
Windows' 16 px glyph. Each glyph is also written at 16 px, its em the
whole icon (actions/16, status/16, devices/16 and emblems/), for menus
and other small icons: scaled down from 22 px its 1 px strokes would be
0.7 px and blur. Both keep Windows' 16 px pixel grid (128 font units a
pixel); the few glyphs drawn half a pixel off it (Back, Forward, Power)
are moved onto it.

Each name is written as given and, unless it already is one, as its
"-symbolic" variant too, which Plasma asks for when it wants a monochrome
glyph.

Like Windows 10, a level shown by part of a glyph (Wi-Fi strength) is
drawn over the whole glyph at 35% (Windows' "background" glyph), and an
off state (Bluetooth, Night Light) is the whole glyph at 35%.

Usage: scripts/theme/mdl2-icons.py DIR [DIR...]
  Each DIR holds glyph SVGs (e.g. ~/Pictures/icons, the user's exports, then
  the whole font from scripts/theme/mdl2-extract.py); the first DIR with a
  glyph wins.
"""
import re
import sys
from pathlib import Path

THEME = Path(__file__).resolve().parents[2] / "icons/windows-modern"

# A glyph: a code point ("E7E8"), a file of DIR ("audio-volume-muted.svg"),
# or layers [(glyph, opacity), …] drawn bottom first.
FAINT = 0.35

WIFI_FULL = "E701"   # Wifi: the full fan Windows draws faintly behind

# Glyphs raised by whole pixels (of Windows' 16), by their bottom layer.
# The Wi-Fi fan sits on the em's bottom edge (its ink 4-16 px): raised 2 px
# its centre is on the tray's other glyphs' line (the speaker's, update's).
RAISE = {WIFI_FULL: 2}


def wifi(level):
    return [(WIFI_FULL, FAINT)] + ([(level, 1)] if level else [])


# Windows 10's battery saver glyphs, by level (0 to 10).
BATTERY_SAVER = [f"E8{0x63 + n:02X}" for n in range(9)] + ["EA94", "EA95"]


def faint(code):
    return [(code, FAINT)]


def update(scheme):
    """Windows 10's update glyph (RestartUpdate) with its status dot
    (UpdateStatusDot) in one of the colour scheme's colours, as Plasma's
    update icons colour theirs by urgency."""
    return [("F83E", 1), ("F83F", 1, scheme)]


# (folder, names, glyph, the glyph's name in Segoe MDL2 Assets)
ICONS = [
    # Start's rail and power menu.
    ("actions", ["application-menu-symbolic"], "E700", "GlobalNavigationButton"),
    ("actions", ["folder-download-symbolic", "download"], "E118", "Download"),
    ("actions", ["system-file-manager-symbolic"], "EC50", "FileExplorer"),
    ("actions", ["preferences-system-symbolic"], "E115", "Settings"),
    ("actions", ["system-shutdown", "system-shutdown-symbolic"], "E7E8", "PowerButton"),
    ("actions", ["system-shutdown-update"], "F83D", "PowerButtonUpdate"),
    ("actions", ["system-suspend", "system-suspend-symbolic"], "E708", "QuietHours (Start's Sleep)"),
    # UpdateRestore: RestartUpdate (F83E) has a gap cut for the update dot.
    ("actions", ["system-reboot", "system-reboot-symbolic"], "E777", "UpdateRestore"),
    ("actions", ["user-symbolic"], "E77B", "Contact"),

    # Arrows and chevrons.
    ("actions", ["arrow-up", "go-up"], "E010", "ScrollChevronUpLegacy"),
    ("actions", ["arrow-down", "go-down"], "E011", "ScrollChevronDownLegacy"),
    ("actions", ["arrow-left"], "E00E", "ScrollChevronLeftLegacy"),
    ("actions", ["arrow-right"], "E00F", "ScrollChevronRightLegacy"),

    # Media controls.
    ("actions", ["media-playback-start"], "E102", "Play"),
    ("actions", ["media-playback-pause"], "E103", "Pause"),
    ("actions", ["media-playback-stop"], "E15B", "Stop"),
    ("actions", ["media-skip-backward"], "E100", "Previous"),
    ("actions", ["media-skip-forward"], "E101", "Next"),
    ("status", ["media-playback-playing"], "E102", "Play"),
    ("status", ["media-playback-paused"], "E103", "Pause"),
    ("status", ["media-playback-stopped"], "E15B", "Stop"),

    # Other actions.
    ("actions", ["view-refresh"], "E72C", "Refresh"),
    ("actions", ["help-contextual"], "E11B", "Help"),
    ("actions", ["window-pin", "pin"], "E141", "Pin"),
    ("actions", ["window-unpin"], "E196", "Unpin"),

    # Toolbar actions: edit, file, view, navigation, windows, text.
    ("actions", ["edit-copy"], "E8C8", "Copy"),
    ("actions", ["edit-cut"], "E8C6", "Cut"),
    ("actions", ["edit-paste"], "E77F", "Paste"),
    ("actions", ["edit-undo"], "E7A7", "Undo"),
    ("actions", ["edit-redo"], "E7A6", "Redo"),
    ("actions", ["edit-delete"], "E74D", "Delete"),
    ("actions", ["edit-clear"], "E894", "Clear"),
    ("actions", ["edit-rename"], "E8AC", "Rename"),
    ("actions", ["edit-select-all"], "E8B3", "SelectAll"),
    ("actions", ["edit-find", "system-search", "search"], "E721", "Search"),
    ("actions", ["document-edit"], "E70F", "Edit"),
    ("actions", ["document-save"], "E74E", "Save"),
    ("actions", ["document-save-as"], "E792", "SaveAs"),
    ("actions", ["document-open"], "E8E5", "OpenFile"),
    ("actions", ["document-print"], "E749", "Print"),
    ("actions", ["document-share"], "E72D", "Share"),
    ("actions", ["folder-new"], "E8F4", "NewFolder"),
    ("actions", ["window-new"], "E8A7", "OpenInNewWindow"),
    ("actions", ["list-add"], "E710", "Add"),
    ("actions", ["list-remove"], "E738", "Remove"),
    ("actions", ["dialog-ok", "dialog-ok-apply"], "E8FB", "Accept"),
    ("actions", ["dialog-cancel"], "E711", "Cancel"),
    ("actions", ["checkmark"], "E73E", "CheckMark"),
    ("actions", ["go-previous"], "E72B", "Back"),
    ("actions", ["go-next"], "E72A", "Forward"),
    ("actions", ["go-home"], "E80F", "Home"),
    ("actions", ["zoom-in"], "E8A3", "ZoomIn"),
    ("actions", ["zoom-out"], "E71F", "ZoomOut"),
    ("actions", ["view-fullscreen"], "E740", "FullScreen"),
    ("actions", ["view-restore"], "E73F", "BackToWindow"),
    ("actions", ["view-sort"], "E8CB", "Sort"),
    ("actions", ["view-filter"], "E71C", "Filter"),
    ("actions", ["view-list-icons"], "F0E2", "GridView"),
    ("actions", ["view-list-details"], "EA37", "List"),
    ("actions", ["view-history"], "E81C", "History"),
    ("actions", ["overflow-menu"], "E712", "More"),
    ("actions", ["configure"], "E115", "Settings"),
    ("actions", ["help-contents"], "E897", "Help"),
    ("actions", ["object-locked"], "E72E", "Lock"),
    ("actions", ["object-unlocked"], "E785", "Unlock"),
    ("actions", ["insert-link"], "E71B", "Link"),
    ("actions", ["mail-attachment"], "E723", "Attach"),
    ("actions", ["mail-send"], "E724", "Send"),
    ("actions", ["bookmarks"], "E8A4", "Bookmarks"),
    ("actions", ["starred"], "E735", "FavoriteStarFill"),
    ("actions", ["non-starred"], "E734", "FavoriteStar"),
    ("actions", ["tag"], "E8EC", "Tag"),
    ("actions", ["flag"], "E7C1", "Flag"),
    ("actions", ["format-text-bold"], "E8DD", "Bold"),
    ("actions", ["format-text-italic"], "E8DB", "Italic"),
    ("actions", ["format-text-underline"], "E8DC", "Underline"),
    ("actions", ["format-justify-left"], "E8E4", "AlignLeft"),
    ("actions", ["format-justify-center"], "E8E3", "AlignCenter"),
    ("actions", ["format-justify-right"], "E8E2", "AlignRight"),
    ("actions", ["format-list-unordered"], "E8FD", "BulletedList"),
    ("actions", ["transform-crop"], "E7A8", "Crop"),
    ("actions", ["object-rotate-right"], "E7AD", "Rotate"),
    ("actions", ["media-playlist-shuffle"], "E8B1", "Shuffle"),
    ("actions", ["media-playlist-repeat"], "E8EE", "RepeatAll"),
    ("actions", ["media-playlist-repeat-song"], "E8ED", "RepeatOne"),
    ("actions", ["media-seek-backward"], "EB9E", "Rewind"),
    ("actions", ["media-seek-forward"], "EB9D", "FastForward"),
    ("actions", ["media-record"], "E7C8", "Record"),

    # Common menu actions, so that the monochrome icons in a menu are all
    # Windows' glyphs, at one size and position (the packs' drawings each
    # had their own). Colour icons of the same names (apps/, places/) stay.
    ("actions", ["system-lock-screen"], "E72E", "Lock"),
    ("actions", ["system-log-out", "application-exit"], "EDE1", "Export"),  # SignOut (F3B1) is not in Windows 10's font
    ("actions", ["system-switch-user"], "E748", "SwitchUser"),
    ("actions", ["document-new"], "E7C3", "Page"),
    ("actions", ["document-open-folder", "folder-open"], "ED25", "OpenFolderHorizontal"),
    ("actions", ["document-close", "dialog-close"], "E8BB", "ChromeClose"),
    ("actions", ["view-preview", "document-preview", "document-print-preview"], "E8FF", "Preview"),
    ("actions", ["view-visible"], "E890", "View"),
    ("actions", ["edit-select-none"], "E8E6", "ClearSelection"),
    ("actions", ["help-about"], "E946", "Info"),
    ("actions", ["help-whatsthis"], "E897", "Help"),
    ("actions", ["mail-message-new"], "E715", "Mail"),
    ("actions", ["mail-reply-sender"], "E8CA", "MailReply"),
    ("actions", ["mail-forward"], "E89C", "MailForward"),
    ("actions", ["view-calendar"], "E787", "Calendar"),
    ("actions", ["configure-shortcuts"], "EDA7", "KeyboardShortcut"),
    ("actions", ["tools-report-bug"], "EBE8", "Bug"),

    # Devices, as Plasma's panels show them (the volume popup's outputs,
    # connected phones…): only the "-symbolic" names, so the colour device
    # icons apps show large (System Settings, Dolphin) stay.
    ("devices", ["audio-speakers-symbolic"], "E7F5", "Speakers"),
    ("devices", ["audio-headphones-symbolic"], "E7F6", "Headphone"),
    ("devices", ["audio-headset-symbolic"], "E95B", "Headset"),
    ("devices", ["audio-input-microphone-symbolic"], "E720", "Microphone"),
    ("devices", ["camera-web-symbolic"], "E960", "Webcam2"),
    ("devices", ["camera-photo-symbolic"], "E722", "Camera"),
    ("devices", ["video-display-symbolic", "monitor-symbolic"], "E7F4", "TVMonitor"),
    ("devices", ["computer-symbolic"], "EC4E", "ThisPC"),
    ("devices", ["computer-laptop-symbolic"], "E7F8", "DeviceLaptopNoPic"),
    ("devices", ["phone-symbolic", "smartphone-symbolic"], "E8EA", "CellPhone"),
    ("devices", ["tablet-symbolic"], "E70A", "Tablet"),
    ("devices", ["printer-symbolic"], "E749", "Print"),
    ("devices", ["scanner-symbolic"], "E8FE", "Scan"),
    ("devices", ["input-keyboard-symbolic"], "E765", "KeyboardClassic"),
    ("devices", ["input-mouse-symbolic"], "E962", "Mouse"),
    ("devices", ["input-touchpad-symbolic"], "EFA5", "Touchpad"),
    ("devices", ["input-gaming-symbolic"], "E7FC", "Game"),
    ("devices", ["drive-harddisk-symbolic"], "EDA2", "HardDrive"),
    ("devices", ["drive-optical-symbolic", "media-optical-symbolic"], "E958", "StorageOptical"),
    ("devices", ["media-flash-sd-mmc-symbolic"], "E7F1", "SDCard"),
    ("devices", ["video-projector-symbolic"], "E95D", "Projector"),

    # Message types and emblems, monochrome only ("-symbolic"): message
    # boxes and Dolphin's file badges use the colour ones, as Windows 10.
    ("status", ["dialog-information-symbolic"], "E946", "Info"),
    ("status", ["dialog-warning-symbolic", "emblem-warning-symbolic"], "E7BA", "Warning"),
    ("status", ["dialog-error-symbolic", "emblem-error-symbolic"], "E783", "Error"),
    ("status", ["dialog-question-symbolic"], "E897", "Help"),
    ("emblems", ["emblem-ok-symbolic", "emblem-default-symbolic"], "E73E", "CheckMark"),
    ("emblems", ["emblem-favorite-symbolic"], "E735", "FavoriteStarFill"),
    ("emblems", ["emblem-important-symbolic"], "E8C9", "Important"),
    ("emblems", ["emblem-shared-symbolic"], "E72D", "Share"),
    ("emblems", ["emblem-synchronizing-symbolic"], "E895", "Sync"),
    ("emblems", ["emblem-locked-symbolic"], "E72E", "Lock"),
    ("emblems", ["emblem-unlocked-symbolic"], "E785", "Unlock"),
    ("emblems", ["emblem-symbolic-link-symbolic"], "E71B", "Link"),
    ("emblems", ["emblem-documents-symbolic"], "E8A5", "Document"),
    ("emblems", ["emblem-music-symbolic"], "EC4F", "MusicNote"),
    ("emblems", ["emblem-photos-symbolic"], "E91B", "Photo"),
    ("emblems", ["emblem-videos-symbolic"], "E714", "Video"),

    # Volume.
    ("status", ["audio-volume-muted", "audio-volume-muted-panel"], "audio-volume-muted.svg", "Mute (the user's drawing)"),
    ("status", ["audio-volume-low-zero-panel", "audio-volume-off"], "E992", "Volume0"),
    ("status", ["audio-volume-low", "audio-volume-low-panel"], "E993", "Volume1"),
    ("status", ["audio-volume-medium", "audio-volume-medium-panel"], "E994", "Volume2"),
    ("status", ["audio-volume-high", "audio-volume-high-panel"], "E995", "Volume3"),
    ("status", ["microphone-sensitivity-low", "microphone-sensitivity-medium",
                "microphone-sensitivity-high"], "EC71", "MicOn"),
    ("status", ["microphone-sensitivity-muted"], "EC54", "MicOff"),

    # Network.
    ("status", ["network-wired", "network-wired-activated", "nm-device-wired"], "E839", "Ethernet"),
    ("status", ["network-offline", "nm-no-connection"], "F384", "NetworkOffline"),
    ("status", ["network-wireless-hotspot"], "E88A", "WifiHotspot"),
    # The network popup's toolbar buttons are checkable: one glyph for
    # both states, as Windows 10's quick-action tiles.
    ("status", ["network-flightmode-on", "network-flightmode-off"], "EC40", "MobAirplane"),
    ("status", ["network-wireless-on", "network-wireless-off"], WIFI_FULL, "Wifi"),
    # Plasma's 0-100 in steps of 20 on Windows 10's four bars; the Wi-Fi
    # list's secured networks (-locked) and the other naming schemes alike.
    ("status", ["network-wireless-connected-00", "network-wireless-0", "network-wireless-0-locked",
                "network-wireless-signal-none", "network-wireless-secure-signal-none",
                "nm-signal-0", "nm-signal-00", "nm-signal-0-secure", "nm-signal-00-secure"],
     wifi(None), "Wifi at 35%"),
    ("status", ["network-wireless-connected-20", "network-wireless-20", "network-wireless-20-locked",
                "network-wireless-signal-weak", "network-wireless-secure-signal-weak",
                "network-wireless-signal-low", "network-wireless-secure-signal-low",
                "nm-signal-25", "nm-signal-25-secure"], wifi("E872"), "Wifi1 over Wifi"),
    ("status", ["network-wireless-connected-40", "network-wireless-40", "network-wireless-40-locked",
                "network-wireless-signal-ok", "network-wireless-secure-signal-ok",
                "nm-signal-50", "nm-signal-50-secure"], wifi("E873"), "Wifi2 over Wifi"),
    ("status", ["network-wireless-connected-60", "network-wireless-60", "network-wireless-60-locked",
                "network-wireless-signal-good", "network-wireless-secure-signal-good",
                "nm-signal-75", "nm-signal-75-secure"], wifi("E874"), "Wifi3 over Wifi"),
    ("status", ["network-wireless-connected-80", "network-wireless-80", "network-wireless-80-locked",
                "network-wireless-connected-100", "network-wireless-100", "network-wireless-100-locked",
                "network-wireless-signal-excellent", "network-wireless-secure-signal-excellent",
                "nm-signal-100", "nm-signal-100-secure", "network-wireless-connected"], WIFI_FULL, "Wifi"),

    # Bluetooth.
    ("status", ["network-bluetooth", "network-bluetooth-activated", "bluetooth-active"], "EC41", "MobBluetooth"),
    ("status", ["network-bluetooth-inactive", "bluetooth-disabled"], faint("EC41"), "MobBluetooth at 35%"),

    # Battery: Plasma's levels in steps of 10 on Windows 10's eleven
    # (Battery0-9 E850-E859, Battery10 E83F; BatteryCharging0-8
    # E85A-E862, BatteryCharging9 E83E, also for a full charging battery).
    *[("status", [f"battery-{n:03d}"], f"E8{0x50 + n // 10:02X}", f"Battery{n // 10}")
      for n in range(0, 100, 10)],
    ("status", ["battery-100"], "E83F", "Battery10"),
    *[("status", [f"battery-{n:03d}-charging"], f"E8{0x5A + n // 10:02X}", f"BatteryCharging{n // 10}")
      for n in range(0, 90, 10)],
    ("status", ["battery-090-charging", "battery-100-charging", "battery-100-charged",
                "battery-full-charged"], "E83E", "BatteryCharging9"),
    # The applet's own icon (its metadata's battery-full, shown in the
    # hidden icons) and the GNOME-style level names.
    ("status", ["battery", "battery-full"], "E83F", "Battery10"),
    ("status", ["battery-good"], "E857", "Battery7"),
    ("status", ["battery-medium"], "E855", "Battery5"),
    ("status", ["battery-low"], "E852", "Battery2"),
    ("status", ["battery-caution"], "E851", "Battery1"),
    ("status", ["battery-empty"], "E850", "Battery0"),
    ("status", ["battery-full-charging"], "E83E", "BatteryCharging9"),
    ("status", ["battery-good-charging"], "E861", "BatteryCharging7"),
    ("status", ["battery-medium-charging"], "E85F", "BatteryCharging5"),
    ("status", ["battery-low-charging"], "E85C", "BatteryCharging2"),
    ("status", ["battery-caution-charging"], "E85B", "BatteryCharging1"),
    ("status", ["battery-empty-charging"], "E85A", "BatteryCharging0"),
    # With a power profile Plasma appends "-profile-<profile>" to the level.
    *[("status", [f"battery-{n:03d}{c}-profile-{prof}" for prof in ("balanced", "performance")],
       (f"E8{0x50 + n // 10:02X}" if n < 100 else "E83F") if not c else
       (f"E8{0x5A + n // 10:02X}" if n < 90 else "E83E"), "Battery / BatteryCharging")
      for n in range(0, 101, 10) for c in ("", "-charging")],
    # Power saver: Windows 10's battery saver (BatterySaver0-8 E863-E86B,
    # BatterySaver9 EA94, BatterySaver10 EA95). Plugged in, Windows turns
    # the saver off and shows the charging battery.
    *[("status", [f"battery-{n:03d}-profile-powersave"], BATTERY_SAVER[n // 10], f"BatterySaver{n // 10}")
      for n in range(0, 101, 10)],
    *[("status", [f"battery-{n:03d}-charging-profile-powersave"],
       f"E8{0x5A + n // 10:02X}" if n < 90 else "E83E", "BatteryCharging")
      for n in range(0, 101, 10)],

    # Notifications keep the theme's bell (the user's choice over Windows
    # 10's Action Center glyphs).

    # The rest of the tray.
    # Updates: the dot's colour says how urgent, as Plasma's (Accent,
    # NeutralText, NegativeText); none pending is the arrow alone.
    ("status", ["software-update-available", "update-low", "updates-notifier"],
     update("ColorScheme-Accent"), "RestartUpdate + UpdateStatusDot (accent)"),
    ("status", ["update-medium"], update("ColorScheme-NeutralText"), "RestartUpdate + UpdateStatusDot (neutral)"),
    ("status", ["software-update-urgent", "update-high"],
     update("ColorScheme-NegativeText"), "RestartUpdate + UpdateStatusDot (negative)"),
    ("status", ["update-none", "updates-notifier-inactive"], "E777", "UpdateRestore"),
    # Discover's notifier once updates are installed and need a restart:
    # Windows 10's restart-required icon, the dot orange.
    ("status", ["system-reboot-update"], update("ColorScheme-NeutralText"), "RestartUpdate + UpdateStatusDot (neutral)"),
    ("status", ["update-busy"], "E895", "Sync"),
    ("status", ["network-vpn", "nm-vpn-active-lock", "nm-vpn-lock"], "E705", "VPN"),
    ("status", ["network-wired-no-route"], "EB56", "EthernetWarning"),
    ("status", ["network-wired-disconnected", "network-wired-unavailable"], "EB55", "EthernetError"),
    ("status", ["preferences-desktop-display-randr"], "EBC6", "Project"),
    ("status", ["printer-printing-symbolic"], "E749", "Print"),
    ("status", ["plasmavault-symbolic"], "E72E", "Lock"),
    ("status", ["kdeconnect-tray"], "E8EA", "CellPhone"),
    ("status", ["input-keyboard-virtual-on"], "E765", "KeyboardClassic"),
    ("status", ["input-keyboard-virtual-off"], faint("E765"), "KeyboardClassic at 35%"),
    ("status", ["bluetooth", "bluetooth-online", "bluetooth-paired", "bluetooth-radio"], "EC41", "MobBluetooth"),
    ("status", ["bluetooth-offline", "bluetooth-inactive"], faint("EC41"), "MobBluetooth at 35%"),

    # Display and devices.
    ("status", ["brightness-high", "brightness-low", "display-brightness-high-symbolic",
                "display-brightness-medium-symbolic", "display-brightness-low-symbolic",
                "display-brightness-symbolic"], "E706", "Brightness"),
    ("status", ["keyboard-brightness-symbolic"], "ED39", "KeyboardBrightness"),
    ("status", ["redshift-status-on"], "F08C", "BlueLight"),
    ("status", ["redshift-status-off"], faint("F08C"), "BlueLight at 35%"),
    ("status", ["klipper-symbolic", "klipper", "clipboard"], "F0E3", "ClipboardList"),
    # Disks & Devices shows the plugged device's own icon.
    ("status", ["device-notifier", "media-removable", "drive-removable-media",
                "drive-removable-media-usb", "drive-removable-media-usb-pendrive"], "E88E", "USB"),
]

# Windows 10's battery is wide and flat (1600 x 768 of the 2048 em):
# at Windows' 16 px it is a 12 x 6 px sliver, and scaled up its 1 px
# outline falls between pixels and blurs. So the battery is drawn here
# instead, on the 22 px grid in Windows 10's style: a 1 px outline
# 18 x 9 px with a terminal, the level a solid bar 1 px inside it; while
# charging, Windows' plug (prongs, socket, stem) on the left of a
# shorter body; in battery saver, a leaf on its stem in the plug's place.
# Its code points stand for these drawings and their level.
BATTERY_LEVELS = {**{f"E8{0x50 + n:02X}": (n / 10, None) for n in range(10)}, "E83F": (1.0, None),
                  **{f"E8{0x5A + n:02X}": (n / 9, "charging") for n in range(9)}, "E83E": (1.0, "charging"),
                  **{code: (n / 10, "saver") for n, code in enumerate(BATTERY_SAVER)}}


def rect(x, y, w, h):
    return f"M{x} {y}h{w}v{h}h{-w}z"


def battery(level, badge):
    left = 5 if badge else 1              # the body's left edge
    right, top, bottom = 19, 7, 16        # its right edge, top and bottom
    shapes = [
        # The body's outline (evenodd: the outer box minus the inner).
        rect(left, top, right - left, bottom - top) + rect(left + 1, top + 1, right - left - 2, bottom - top - 2),
        rect(right, 10, 1, 3),            # the terminal
    ]
    inner = right - left - 4              # the bar's full width
    bar = round(inner * level)
    if bar:
        shapes.append(rect(left + 2, top + 2, bar, bottom - top - 4))
    if badge == "charging":
        shapes += [rect(1, 4, 1, 2), rect(3, 4, 1, 2),          # prongs
                   rect(0, 6, 5, 1), rect(0, 7, 1, 2), rect(4, 7, 1, 2), rect(1, 9, 3, 1),  # socket
                   rect(2, 10, 1, 7)]                           # stem
    elif badge == "saver":
        shapes += [rect(2, 4, 1, 1), rect(1, 5, 1, 1), rect(3, 5, 1, 1),  # the leaf's tip
                   rect(0, 6, 1, 2), rect(4, 6, 1, 2),          # its sides
                   rect(1, 8, 1, 1), rect(3, 8, 1, 1),          # its base
                   rect(2, 6, 1, 11)]                           # the vein and stem
    body = "\n".join(f'  <path class="ColorScheme-Text" style="fill:currentColor;fill-rule:evenodd" d="{d}"/>'
                     for d in shapes)
    return "0 0 22 22", body


TEMPLATE = """<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="{viewbox}">
  <!-- Segoe MDL2 Assets {source}: Windows 10's shell glyph.
       Generated by scripts/theme/mdl2-icons.py. -->
  <defs>
    <style type="text/css" id="current-color-scheme">
      .ColorScheme-Text {{ color:#232629; }}
      .ColorScheme-Accent {{ color:#3daee9; }}
      .ColorScheme-NeutralText {{ color:#f67400; }}
      .ColorScheme-NegativeText {{ color:#da4453; }}
    </style>
  </defs>
{paths}
</svg>
"""


def straight_edges(d):
    """The x of each vertical and the y of each horizontal line segment of
    an SVG path, at least half a pixel long (64 units)."""
    tokens = re.findall(r"[A-Za-z]|-?(?:\d+\.?\d*|\.\d+)(?:[eE]-?\d+)?", d)
    args = {"M": 2, "L": 2, "H": 1, "V": 1, "Q": 4, "T": 2, "C": 6, "S": 4, "A": 7, "Z": 0}
    xs, ys = [], []
    cmd, i, x, y, start = "M", 0, 0.0, 0.0, (0.0, 0.0)

    def line(x0, y0, x1, y1):
        if x0 == x1 and abs(y1 - y0) >= 64:
            xs.append(x0)
        if y0 == y1 and abs(x1 - x0) >= 64:
            ys.append(y0)
    while i < len(tokens):
        if tokens[i].isalpha():
            cmd = tokens[i]
            i += 1
            if cmd in "Zz":
                line(x, y, *start)
                x, y = start
                continue
        n = args[cmd.upper()]
        vals = [float(v) for v in tokens[i:i + n]]
        i += n
        rel = cmd.islower()
        up = cmd.upper()
        if up == "H":
            nx, ny = (x + vals[0] if rel else vals[0]), y
        elif up == "V":
            nx, ny = x, (y + vals[0] if rel else vals[0])
        else:
            nx, ny = vals[-2:]
            if rel:
                nx, ny = x + nx, y + ny
        if up in "LHV":
            line(x, y, nx, ny)
        if up == "M":
            start = (nx, ny)
            cmd = "l" if rel else "L"  # repeated coordinates after M are lines
        x, y = nx, ny
    return xs, ys


def grid_shift(paths, unit):
    """How far (x, y, in font units) to move a glyph so that its straight
    edges land on whole pixels of `unit` units: half a pixel along an axis
    whose edges mostly sit half a pixel off, else nothing."""
    xs, ys = [], []
    for d in paths:
        ex, ey = straight_edges(d)
        xs += ex
        ys += ey

    def shift(edges):
        half = sum(1 for e in edges if abs(e % unit - unit / 2) < 1)
        whole = sum(1 for e in edges if min(e % unit, unit - e % unit) < 1)
        return unit / 2 if half > whole else 0
    return shift(xs), shift(ys)


def read(srcs, glyph: str):
    name = glyph if glyph.endswith(".svg") else f"uni{glyph}_SegoeMDL2Assets.svg"
    file = next((src / name for src in srcs if (src / name).is_file()), None)
    if file is None:
        return None
    text = file.read_text()
    viewbox = re.search(r'viewBox="([^"]+)"', text)
    paths = re.findall(r'<path\b[^>]*?\bd="([^"]+)"', text, re.S)
    if not viewbox or not paths:
        sys.exit(f"{file}: no viewBox or no path")
    return viewbox.group(1), [" ".join(d.split()) for d in paths]


def convert(src: Path, glyph, label: str, size: int = 22):
    """The icon's SVG at 22 px (the glyph 16 px, padded) or 16 px (the
    glyph's em the whole icon); None for a drawing that has no 16 px
    version (the battery, the user's own drawings): the 22 px one is
    used."""
    if isinstance(glyph, str) and glyph in BATTERY_LEVELS:
        if size != 22:
            return None, None
        box, body = battery(*BATTERY_LEVELS[glyph])
        return TEMPLATE.format(size=size, viewbox=box, source=f"{label}, drawn after U+{glyph}", paths=body), None
    layers = glyph if isinstance(glyph, list) else [(glyph, 1)]
    if size != 22 and any(code.endswith(".svg") for code, *_ in layers):
        return None, None
    viewbox, body, paths = None, [], []
    for code, opacity, *scheme in layers:
        found = read(src, code)
        if found is None:
            return None, code
        viewbox = viewbox or found[0]
        paths += found[1]
        style = "fill:currentColor" + ("" if opacity == 1 else f";fill-opacity:{opacity}")
        cls = scheme[0] if scheme else "ColorScheme-Text"
        body += [f'  <path class="{cls}" style="{style}" d="{d}"/>' for d in found[1]]
    # The glyph's em (0 to the box's height, 2048) is 16 px: 128 units a
    # pixel, as Windows draws it at 16 px, so its edges land on whole
    # pixels. A square box from the em's origin: the export's own box
    # (-10 0 2058 2048) would scale it to 15.94 px, a fraction off the
    # grid, and blur every edge. At 22 px the em is padded 3 px around.
    h = float(viewbox.split()[3])
    unit = h / 16
    pad = unit * 3 if size == 22 else 0
    dx, dy = grid_shift(paths, unit)
    raise_ = RAISE.get(layers[0][0], 0) * unit
    box = " ".join(f"{v:g}" for v in (-pad - dx, -pad + raise_ - dy, h + 2 * pad, h + 2 * pad))
    codes = " + ".join(c if c.endswith(".svg") else f"U+{c}" for c, *_ in layers)
    return TEMPLATE.format(size=size, viewbox=box, source=f"{codes} {label}", paths="\n".join(body)), None


# The folders holding monochrome icons. A name is written over its copies
# there (an older drawing left in devices/ would win over status/); a
# colour icon of the same name (apps/, places/, mimetypes/…) stays.
MONOCHROME = ("actions", "status", "devices")


# Where the 16 px versions go: a folder of 16 px icons beside each
# monochrome one; emblems/ is already 16 px.
SMALL = {"actions": "actions/16", "status": "status/16", "devices": "devices/16", "emblems": "emblems"}


def main(*folders: str) -> None:
    src = [Path(folder).expanduser() for folder in folders]
    written, missing = 0, set()
    for sub, names, glyph, label in ICONS:
        svg, absent = convert(src, glyph, label)
        if svg is None:
            missing.add(f"{absent} ({', '.join(names)})")
            continue
        small, _ = convert(src, glyph, label, 16)
        for name in names:
            for variant in [name] if name.endswith("-symbolic") else [name, name + "-symbolic"]:
                dirs = [d for d in MONOCHROME if (THEME / d / f"{variant}.svg").is_file()] or [sub]
                for d in dirs:
                    if d != "emblems":
                        (THEME / d / f"{variant}.svg").write_text(svg)
                        written += 1
                    if small:
                        target = THEME / SMALL[d] / f"{variant}.svg"
                        target.parent.mkdir(exist_ok=True)
                        target.write_text(small)
                        written += 1
    print(f"{written} icons written to {THEME}")
    for m in sorted(missing):
        print(f"  in none of the folders: {m}")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(*sys.argv[1:])
