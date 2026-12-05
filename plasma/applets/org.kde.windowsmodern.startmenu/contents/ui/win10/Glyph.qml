/*
    SPDX-FileCopyrightText: 2026 Windows Modern contributors

    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick
import QtCore
import Qt.labs.folderlistmodel

import "../code/glyphs.js" as Glyphs

// One of the menu's 16 px glyphs, in a colour. Windows 10's own (Segoe MDL2
// Assets, which is never shipped here) when the user installed them with
// scripts/install-mdl2-glyphs.sh, in white or black, whichever the colour
// is closer to; otherwise the menu's drawing (code/glyphs.js), in the
// colour itself.
Item {
    id: glyph

    property string name
    property color color: "white"

    width: 16
    height: 16

    readonly property bool light: glyph.color.hslLightness >= 0.5
    readonly property bool windows: windowsGlyph.status === Image.Ready

    // Whether the user installed this glyph: asked of the folder first, so
    // a glyph that is not there is never loaded (each miss logged a
    // warning).
    readonly property url folder: StandardPaths.writableLocation(StandardPaths.GenericDataLocation) + "/windows-modern/glyphs"
    readonly property string fileName: glyph.name + (glyph.light ? "-white" : "-black") + ".svg"
    FolderListModel {
        id: installed
        folder: glyph.folder
        nameFilters: glyph.name ? [glyph.fileName] : []
        showDirs: false
    }

    Image {
        id: windowsGlyph

        anchors.fill: parent
        visible: glyph.windows
        opacity: glyph.color.a
        sourceSize: Qt.size(glyph.width, glyph.height)
        source: glyph.name && installed.status === FolderListModel.Ready && installed.count > 0
                ? glyph.folder + "/" + glyph.fileName : ""
    }

    Image {
        anchors.fill: parent
        visible: !glyph.windows
        sourceSize: Qt.size(glyph.width, glyph.height)
        smooth: false
        source: glyph.name && !glyph.windows
                ? "data:image/svg+xml;base64," + Qt.btoa(Glyphs.svg(glyph.name, glyph.color.r, glyph.color.g, glyph.color.b, glyph.color.a))
                : ""
    }
}
