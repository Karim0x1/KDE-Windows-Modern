/*
    SPDX-FileCopyrightText: 2026 Windows Modern contributors

    SPDX-License-Identifier: GPL-3.0-or-later

    Windows 10's Start logo, 16 px, sharp at any scale.

    At 100% it is the icon theme's start-here: Windows 10's 16 px pixels as
    measured. Scaled (125%, 175%...) those pixels would land between the
    screen's: each 1 px row of the drawing turns into a blurred band. The
    logo is then drawn from its shape instead, laid out in device pixels:
    four panes, the gaps between them whole device pixels wide on whole
    device pixels, only the slanted top and bottom edges antialiased (as
    Windows draws them). The parent puts it on a whole device pixel.
*/

import QtQuick
import QtQuick.Shapes

import org.kde.kirigami as Kirigami

Item {
    id: logo

    // The icon (the applet's "icon" setting) and the logo's colour.
    property var source: "start-here"
    property color color: "white"
    // Draw the icon as given (outside a panel: any icon, its own colours).
    property bool isMask: true

    // The window's own scale: Screen.devicePixelRatio is the output's
    // integer scale (2 at 175%), not the one the window draws at.
    readonly property real dpr: Window.window ? Window.window.devicePixelRatio : 1
    readonly property bool scaled: isMask && Math.abs(dpr - 1) > 0.001 && source === "start-here"

    // 16 px rounded to whole device pixels (28 at 175%).
    readonly property int deviceSize: Math.round(16 * dpr)
    implicitWidth: deviceSize / dpr
    implicitHeight: deviceSize / dpr

    Kirigami.Icon {
        anchors.fill: parent
        visible: !logo.scaled
        roundToIconSize: false
        source: logo.source
        active: false
        isMask: logo.isMask
        color: logo.color
    }

    Shape {
        id: shape

        anchors.fill: parent
        visible: logo.scaled
        preferredRendererType: Shape.CurveRenderer

        // Measured at 100%: the gaps are column 6 and row 7 of 16; the top
        // edge falls 2 px from left to right (y = 2 - x / 8), the bottom
        // one mirrors it. Gaps: 1 px at 100%, 2 at 175%.
        readonly property real d: logo.dpr
        readonly property int n: logo.deviceSize
        readonly property int gap: Math.max(1, Math.round(d))
        readonly property int gx0: Math.round(6 * d)
        readonly property int gx1: gx0 + gap
        readonly property int gy0: Math.round(7 * d)
        readonly property int gy1: gy0 + gap
        readonly property real slant: 2 * d

        // Device px to the item's logical px.
        function p(x, y) {
            return Qt.point(x / d, y / d);
        }
        function edgeTop(x) {
            return slant * (1 - x / n);
        }
        function edgeBottom(x) {
            return n - edgeTop(x);
        }

        ShapePath {
            strokeWidth: -1
            fillColor: logo.color
            // Top left, top right, bottom left, bottom right.
            PathPolyline {
                path: [shape.p(0, shape.edgeTop(0)), shape.p(shape.gx0, shape.edgeTop(shape.gx0)), shape.p(shape.gx0, shape.gy0), shape.p(0, shape.gy0), shape.p(0, shape.edgeTop(0))]
            }
            PathPolyline {
                path: [shape.p(shape.gx1, shape.edgeTop(shape.gx1)), shape.p(shape.n, 0), shape.p(shape.n, shape.gy0), shape.p(shape.gx1, shape.gy0), shape.p(shape.gx1, shape.edgeTop(shape.gx1))]
            }
            PathPolyline {
                path: [shape.p(0, shape.gy1), shape.p(shape.gx0, shape.gy1), shape.p(shape.gx0, shape.edgeBottom(shape.gx0)), shape.p(0, shape.edgeBottom(0)), shape.p(0, shape.gy1)]
            }
            PathPolyline {
                path: [shape.p(shape.gx1, shape.gy1), shape.p(shape.n, shape.gy1), shape.p(shape.n, shape.n), shape.p(shape.gx1, shape.edgeBottom(shape.gx1)), shape.p(shape.gx1, shape.gy1)]
            }
        }
    }
}
