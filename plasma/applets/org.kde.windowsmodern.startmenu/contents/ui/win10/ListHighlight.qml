/*
    SPDX-FileCopyrightText: 2026 Windows Modern contributors

    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick

/**
 * Windows 10's highlight under a row of the Start menu's lists (the
 * applications and the search results): lit while hovered (or selected),
 * more while pressed. Colours in Style.qml. The row's content shrinks while
 * pressed (ApplicationRow.pressed).
 */
Rectangle {
    id: highlight

    property bool lit: false
    property bool pressed: false

    visible: highlight.lit
    color: highlight.pressed ? style.pressed : style.listHover

    Style {
        id: style
    }
}
