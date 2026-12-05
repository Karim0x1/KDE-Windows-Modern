/*
    SPDX-FileCopyrightText: 2026 Windows Modern contributors

    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami

// One of the menu's 16 px glyphs: a 22 px monochrome icon of the icon theme
// (`source`, an icon name such as "system-shutdown-symbolic"), drawn in
// `color`. The windows-modern icon theme carries Windows 10's own glyphs
// under those names (scripts/theme/mdl2-icons.py); another icon theme
// gives its own. Icons keep a margin (the glyph is 16 of 22 px, as in
// Breeze), so a 22 px icon draws Windows' 16 px glyph.
Kirigami.Icon {
    width: 22
    height: 22
    isMask: true
    roundToIconSize: false
}
