/*
    SPDX-FileCopyrightText: 2013 Sebastian Kügler <sebas@kde.org>
    SPDX-FileCopyrightText: 2015 Marco Martin <mart@kde.org>

    SPDX-License-Identifier: LGPL-2.0-or-later
*/

import QtQuick

import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

// Windows 10's "Show hidden icons" button, measured at 100%: a 24 px
// button (1 px from the first icon) with a 12 x 7 px chevron drawn in a
// 1 px line, pointing away from the taskbar. Lit only while hovered: the
// flyout being open changes neither the button nor the chevron.
PlasmaCore.ToolTipArea {
    id: tooltip

    property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property int buttonSize: 24
    implicitWidth: vertical ? Kirigami.Units.iconSizes.smallMedium : buttonSize + 1
    implicitHeight: vertical ? buttonSize + 1 : Kirigami.Units.iconSizes.smallMedium
    activeFocusOnTab: true

    Accessible.name: subText
    Accessible.description: i18n("Show all the items in the system tray in a popup")
    Accessible.role: Accessible.Button
    Accessible.onPressAction: systemTrayState.expanded = !systemTrayState.expanded

    Keys.onPressed: event => {
        switch (event.key) {
        case Qt.Key_Space:
        case Qt.Key_Enter:
        case Qt.Key_Return:
        case Qt.Key_Select:
            systemTrayState.expanded = !systemTrayState.expanded;
        }
    }

    subText: i18n("Show hidden icons")
    active: Plasmoid.configuration.showTooltips

    property bool wasExpanded

    TapHandler {
        onPressedChanged: {
            if (pressed) {
                tooltip.wasExpanded = systemTrayState.expanded;
            }
        }
        onTapped: (eventPoint, button) => {
            systemTrayState.expanded = !tooltip.wasExpanded;
            root.hiddenLayout.currentIndex = -1;
        }
    }

    HoverHandler {
        id: hover
    }

    // The button, over the taskbar's whole thickness. x and y are never
    // mirrored: the gap stays after the button, as for the icons.
    Item {
        id: button
        x: tooltip.vertical ? -root.barInsetLeft : 0
        y: tooltip.vertical ? 0 : -root.barInsetTop
        width: tooltip.vertical ? tooltip.width + root.barInsetLeft + root.barInsetRight : tooltip.buttonSize
        height: tooltip.vertical ? tooltip.buttonSize : tooltip.height + root.barInsetTop + root.barInsetBottom

        Rectangle {
            anchors.fill: parent
            color: root.litColor
            visible: hover.hovered || tooltip.activeFocus
        }

        Canvas {
            id: chevron
            anchors.fill: parent

            readonly property color color: Kirigami.Theme.textColor
            onColorChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()

            // Which way the chevron points: away from the taskbar.
            readonly property int edge: Plasmoid.location
            onEdgeChanged: requestPaint()

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.strokeStyle = color;
                ctx.lineWidth = 1;
                // Measured on a 40 px taskbar: ink from x 6 to 17 of the
                // button, rows 16 to 22 (a 45° line, apex between the
                // middle columns), so its centre lies 0.5 px above the
                // taskbar's middle.
                const cx = Math.round(width / 2);
                const cy = Math.round(height / 2) - 0.5;
                // Points of an upward chevron, relative to the centre;
                // turned for the other edges.
                const points = [[-5.5, 3], [0, -2.5], [5.5, 3]];
                const turn = ([dx, dy]) => {
                    switch (edge) {
                    case PlasmaCore.Types.TopEdge:
                        return [dx, -dy];
                    case PlasmaCore.Types.LeftEdge:
                        return [-dy, dx];
                    case PlasmaCore.Types.RightEdge:
                        return [dy, dx];
                    default:
                        return [dx, dy];
                    }
                };
                ctx.beginPath();
                points.map(turn).forEach(([dx, dy], i) => {
                    if (i === 0) {
                        ctx.moveTo(cx + dx, cy + dy);
                    } else {
                        ctx.lineTo(cx + dx, cy + dy);
                    }
                });
                ctx.stroke();
            }
        }
    }
}
