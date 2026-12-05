/*
    SPDX-FileCopyrightText: 2026 Windows Modern contributors

    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick

import org.kde.ksvg as KSvg

// One of the theme's surfaces (widgets/windowsmodern-surfaces), opaque or
// translucent with the panel; its opaque colour where the theme has none
// (another Plasma theme, or an older copy of ours).
Item {
    id: surface
    required property string imagePath
    required property string elementId
    required property color fallback

    KSvg.Svg {
        id: svg
        imagePath: surface.imagePath
    }
    readonly property bool themed: svg.imagePath !== "" && svg.hasElement(elementId)

    KSvg.SvgItem {
        anchors.fill: parent
        visible: surface.themed
        svg: svg
        elementId: surface.elementId
    }
    Rectangle {
        anchors.fill: parent
        visible: !surface.themed
        color: surface.fallback
    }
}
