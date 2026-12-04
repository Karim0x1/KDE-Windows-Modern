/*
    SPDX-FileCopyrightText: 2026 Windows Modern contributors

    SPDX-License-Identifier: GPL-2.0-or-later
*/

// Windows 10's "running" bar: 2 px along the panel's screen edge. A running
// app in the background has a bar inset from both ends; hovering it, or the
// app being active, stretches the bar to the full button, animated. A
// hovered button's bar is lit like its tile.
//
// An app with several windows looks like a stack of buttons: the last few
// pixels are the back button, split off by a seam, both shaded on the tile
// (when it is lit) and on the bar, each by its own theme element. Measured
// on Windows 10 at 100 %: with the bar full, the back button is 3 px and
// the seam in front of it 1 px; with the bar inset 4 px, the seam is 35 px
// into the 48 px tile (an 8 px back segment on the bar, 9 px further in).
//
// The item covers the button's tile: Task.qml leaves the 1 px gap between
// buttons outside it. Colours come from the theme's widgets/tasks.svg; a
// theme without them gets the accent colour and no stack. This file is
// local to Windows Modern: upstream's task manager has no such bar.

pragma ComponentBehavior: Bound

import QtQuick

import org.kde.ksvg as KSvg
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

Item {
    id: indicator

    // The task's state, set by Task.qml.
    required property bool running      // a window, not a launcher or a starting app
    required property bool hovered      // and the hover effect is on
    required property bool active
    required property bool urgent
    required property bool grouped      // more than one window
    property bool animated: true

    readonly property int location: Plasmoid.location
    readonly property bool vertical: location === PlasmaCore.Types.LeftEdge || location === PlasmaCore.Types.RightEdge
    // The theme lights the tile in these states (Task.qml's frame prefixes).
    readonly property bool tileLit: hovered || active || urgent
    readonly property bool expanded: hovered || active
    readonly property bool stacked: running && grouped

    // The tile's size along the panel.
    readonly property real span: vertical ? height : width
    readonly property int thickness: 2
    // Measured on Windows 10 (a 60 px tile at 125 %): the resting bar is
    // inset 5 px at each end, the back button of a stack is 4 px wide.
    readonly property real restingInset: Math.round(span / 12)
    property real inset: expanded ? 0 : restingInset
    readonly property int backSize: Math.round(span / 16)
    // Seam position, from the tile's start along the panel: 2 x inset + 1
    // further in at rest, following the inset as it animates.
    readonly property real seamAt: span - backSize - 1
        - (restingInset > 0 ? inset * (2 * restingInset + 1) / restingInset : 0)

    Behavior on inset {
        enabled: indicator.animated
        NumberAnimation {
            duration: Kirigami.Units.shortDuration
            easing.type: Easing.OutCubic
        }
    }

    visible: running

    KSvg.Svg {
        id: tasksSvg
        imagePath: "widgets/tasks"
    }

    // The bar.
    Item {
        id: bar

        readonly property bool atStart: indicator.location === PlasmaCore.Types.TopEdge
            || indicator.location === PlasmaCore.Types.LeftEdge

        x: indicator.vertical ? (atStart ? 0 : indicator.width - indicator.thickness) : indicator.inset
        y: indicator.vertical ? indicator.inset : (atStart ? 0 : indicator.height - indicator.thickness)
        width: indicator.vertical ? indicator.thickness : indicator.width - 2 * indicator.inset
        height: indicator.vertical ? indicator.height - 2 * indicator.inset : indicator.thickness

        readonly property string element: indicator.urgent ? "indicator-attention"
            : indicator.hovered ? "indicator-hover" : "indicator"

        KSvg.SvgItem {
            anchors.fill: parent
            svg: tasksSvg
            elementId: bar.element
            visible: tasksSvg.hasElement(bar.element)
        }
        Rectangle {
            anchors.fill: parent
            color: indicator.urgent ? Kirigami.Theme.neutralTextColor : Kirigami.Theme.highlightColor
            visible: !tasksSvg.hasElement(bar.element)
        }
    }

    // A group's back button and the seam in front of it, on the lit tile
    // (all but the bar's rows) and on the bar.
    Repeater {
        model: [
            { element: "stack-seam", onBar: false, start: 0, size: 1 },
            { element: "stack-back", onBar: false, start: 1, size: indicator.span - indicator.seamAt - 1 },
            { element: "stack-bar-seam", onBar: true, start: 0, size: 1 },
            { element: "stack-bar-back", onBar: true, start: 1, size: indicator.span - indicator.inset - indicator.seamAt - 1 },
        ]

        KSvg.SvgItem {
            required property var modelData

            svg: tasksSvg
            elementId: modelData.element
            visible: indicator.stacked && (modelData.onBar || indicator.tileLit)
                && tasksSvg.hasElement(modelData.element)

            // Across the panel: the bar's rows, or the tile's other rows.
            readonly property real across: indicator.vertical ? indicator.width : indicator.height
            readonly property real acrossStart: modelData.onBar
                ? (bar.atStart ? 0 : across - indicator.thickness)
                : (bar.atStart ? indicator.thickness : 0)
            readonly property real acrossSize: modelData.onBar ? indicator.thickness : across - indicator.thickness
            readonly property real alongStart: indicator.seamAt + modelData.start

            x: indicator.vertical ? acrossStart : alongStart
            y: indicator.vertical ? alongStart : acrossStart
            width: indicator.vertical ? acrossSize : modelData.size
            height: indicator.vertical ? modelData.size : acrossSize
        }
    }
}
