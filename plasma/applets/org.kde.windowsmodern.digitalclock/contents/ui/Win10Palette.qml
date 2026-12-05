/*
    SPDX-FileCopyrightText: 2026 Windows Modern contributors

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami

// Windows 10's clock and calendar flyout colours, measured in a Windows 10
// VM at 100% in dark and light mode. Windows draws most of them as its
// "base" colour (white in dark mode, black in light mode) at an opacity
// over the flyout; the values below are the resulting solid colours.
QtObject {
    readonly property bool isDark: {
        const bg = Kirigami.Theme.backgroundColor;
        return (bg.r * 0.299 + bg.g * 0.587 + bg.b * 0.114) < 0.5;
    }

    // The line under the flyout's header. (The flyout's own grey, #1F1F1F
    // / #E4E4E4 opaque, is the theme's "clock-flyout" surface: it follows
    // the panel's opacity.)
    readonly property color separator:  isDark ? "#4C4C4C" : "#B6B6B6"

    // Base at 100%, 60% and 40%: text, hovered links, pressed links and
    // the days of other months.
    readonly property color text:       isDark ? "#FFFFFF" : "#000000"
    readonly property color textMedium: isDark ? "#A5A5A5" : "#5B5B5B"
    readonly property color textDim:    isDark ? "#797979" : "#898989"

    // The month title (white when hovered) and the paging chevrons.
    readonly property color title:      isDark ? "#DFDFDF" : "#212121"
    readonly property color chevron:    isDark ? "#CDCDCD" : "#3A3A3A"

    // Links: the long date and "Date and time settings" (the accent's
    // light / dark shade for #0078D7).
    readonly property color link:       isDark ? "#A6D8FF" : "#004275"

    // A hovered day or month: a 2 px ring.
    readonly property color hoverRing:  isDark ? "#797979" : "#F4F4F4"

    // Today and the selected day. Today, when also selected, is a ring, a
    // 2 px gap of this colour, then the fill. Windows 10's default accent,
    // in both modes (the colour schemes still carry Windows 11's, which is
    // light blue in dark mode, under white text).
    readonly property color accent:     "#0078D7"
    readonly property color accentText: "#FFFFFF"
    readonly property color accentGap:  isDark ? "#000000" : "#FFFFFF"
}
