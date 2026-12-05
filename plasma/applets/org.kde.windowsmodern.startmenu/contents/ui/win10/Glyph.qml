/*
    SPDX-FileCopyrightText: 2026 Windows Modern contributors

    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick

import "../code/glyphs.js" as Glyphs

// One of the menu's 16 px line glyphs (code/glyphs.js), in a colour.
Image {
    property string name
    property color color: "white"
    width: 16
    height: 16
    sourceSize: Qt.size(width, height)
    smooth: false
    source: name ? "data:image/svg+xml;base64," + Qt.btoa(Glyphs.svg(name, color.r, color.g, color.b, color.a)) : ""
}
