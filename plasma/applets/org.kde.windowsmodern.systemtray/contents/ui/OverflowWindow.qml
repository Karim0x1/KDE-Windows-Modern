/*
    SPDX-FileCopyrightText: 2026 Windows Modern contributors

    SPDX-License-Identifier: LGPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick

import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

// The chevron's flyout: Windows 10's grid of hidden icons (HiddenItemsView),
// a flat square against the taskbar, centred on the chevron, with no
// frame. Its own window, sized by the grid: the applet popup sizes its
// window from the content plus the frame's padding, which changes while
// Plasma places it (the grid came out 2 px short, then 8 px tall).
// Same approach as the taskbar's jump list (icontasks JumpListWindow.qml).
PlasmaCore.PopupPlasmaWindow {
    id: overflow

    readonly property alias layout: grid.layout

    width: grid.implicitWidth
    height: grid.implicitHeight

    animated: true
    removeBorderStrategy: Plasmoid.location === PlasmaCore.Types.Floating
        ? PlasmaCore.AppletPopup.AtScreenEdges
        : PlasmaCore.AppletPopup.AtScreenEdges | PlasmaCore.AppletPopup.AtPanelEdges
    popupDirection: switch (Plasmoid.location) {
        case PlasmaCore.Types.TopEdge:
            return Qt.BottomEdge;
        case PlasmaCore.Types.LeftEdge:
            return Qt.RightEdge;
        case PlasmaCore.Types.RightEdge:
            return Qt.LeftEdge;
        default:
            return Qt.TopEdge;
    }
    hideOnWindowDeactivate: !Plasmoid.configuration.pin

    onVisibleChanged: {
        if (visible) {
            requestActivate();
            grid.layout.forceActiveFocus();
            systemTrayState.oldVisualIndex = systemTrayState.newVisualIndex = -1;
        }
    }

    // The theme's frame is an item in the (transparent) window: hidden, the
    // grid covers the whole window. KWin still draws the shadow.
    readonly property Item themeFrame: {
        for (const child of overflow.contentItem.children) {
            if (String(child).startsWith("PlasmaQuick::DialogBackground")) {
                return child;
            }
        }
        return null;
    }
    Binding {
        target: overflow.themeFrame
        when: target !== null
        property: "visible"
        value: false
    }

    mainItem: Item {
        implicitWidth: overflow.width - overflow.leftPadding - overflow.rightPadding
        implicitHeight: overflow.height - overflow.topPadding - overflow.bottomPadding
        Keys.onEscapePressed: systemTrayState.expanded = false
    }

    // Over the whole window, the frame's padding included.
    Rectangle {
        parent: overflow.contentItem
        z: 1000
        anchors.fill: parent
        color: root.overflowColor

        HiddenItemsView {
            id: grid
            anchors.fill: parent
            Keys.onEscapePressed: systemTrayState.expanded = false
        }
    }
}
