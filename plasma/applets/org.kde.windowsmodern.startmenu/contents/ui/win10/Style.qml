/*
    SPDX-FileCopyrightText: 2026 Windows Modern contributors

    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick

import org.kde.kirigami as Kirigami

// Windows 10's Start colours, measured in a Windows 10 VM at 100%
// (transparency effects off). The menu itself is the theme's "start-menu"
// surface (#1F1F1F dark, #E4E4E4 light); what lies on it is white over
// that surface, so it stays right when the menu turns translucent with
// the panel:
//   tile                           #353535 / #EFEFEF  (white 9.8% / 41%)
//   hovered tile's 2 px border     #9A9A9A / #F7F7F7  (white 55% / 70%)
//   expanded rail                  #2C2C2C / #E9E9E9  ("start-pane")
//   hovered rail button or menu row, closed rail, open rail or power
//   menu alike                     white 9.8% / 59%   (#353535 / #F4F4F4
//                                  on the menu)
//   pressed, the same              white 20% / 41%    (#4C4C4C / #EFEFEF)
//   hovered applications list row  white 9.8% / 41%   (#353535 / #EFEFEF),
//   pressed                        white 20% / 41%    (#4C4C4C / #EFEFEF),
//                                  its icon and name shrunk to 98%
// Text is white or black.
// Kirigami.Theme resolves nothing in an invisible item (it reads black):
// the style is a visible item with no size.
Item {
    width: 0
    height: 0

    // Dark when the theme's text is light, as the applications list's
    // labels (Kirigami.Theme.textColor) show it.
    readonly property bool dark: Kirigami.Theme.textColor.hslLightness > 0.5

    readonly property color text: dark ? "#FFFFFF" : "#000000"

    readonly property color tile: dark ? Qt.rgba(1, 1, 1, 0.098) : Qt.rgba(1, 1, 1, 0.41)
    readonly property color hover: dark ? Qt.rgba(1, 1, 1, 0.098) : Qt.rgba(1, 1, 1, 0.59)
    readonly property color pressed: dark ? Qt.rgba(1, 1, 1, 0.20) : Qt.rgba(1, 1, 1, 0.41)
    readonly property color listHover: dark ? Qt.rgba(1, 1, 1, 0.098) : Qt.rgba(1, 1, 1, 0.41)
    readonly property color tileBorder: dark ? Qt.rgba(1, 1, 1, 0.55) : Qt.rgba(1, 1, 1, 0.70)
    // The expanded rail's shadow on the list (about 22% black at its edge).
    readonly property color shadow: Qt.rgba(0, 0, 0, 0.22)
    readonly property color accent: Kirigami.Theme.highlightColor
    // Menus (power): #2B2B2B / #E4E4E4 ("start-popup") with a 1 px border.
    readonly property color menuBorder: dark ? "#1C1C1C" : "#C5C5C5"
    readonly property color textDisabled: dark ? Qt.rgba(1, 1, 1, 0.4) : Qt.rgba(0, 0, 0, 0.4)

    // The surfaces' opaque colours, where the theme has no surface.
    readonly property color menu: dark ? "#1F1F1F" : "#E4E4E4"
    readonly property color pane: dark ? "#2C2C2C" : "#E9E9E9"
    readonly property color popup: dark ? "#2B2B2B" : "#E4E4E4"
}
