/*
    SPDX-FileCopyrightText: 2026 Windows Modern contributors

    SPDX-License-Identifier: LGPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick

import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.ksvg as KSvg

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
    // The theme's solid frame, hidden below: its mask (the region KWin
    // blurs behind the window) is square, the others' have Windows 11's
    // rounded corners.
    backgroundHints: PlasmaCore.PopupPlasmaWindow.SolidBackground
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

    // Over the whole window, the frame's padding included. The grey is
    // the theme's ("hidden-icons" in widgets/windowsmodern-surfaces.svg)
    // and follows the panel's opacity, as every popup of a panel applet
    // does: solid/ while the panel is opaque, else translucent while
    // KWin's Blur effect is on.
    KSvg.SvgItem {
        parent: overflow.contentItem
        z: 1000
        anchors.fill: parent
        imagePath: (Plasmoid.containmentDisplayHints & PlasmaCore.Types.ContainmentPrefersOpaqueBackground)
            ? "solid/widgets/windowsmodern-surfaces" : "widgets/windowsmodern-surfaces"
        elementId: "hidden-icons"

        // The tray flyouts' 1 px border, on the edges the window keeps
        // (none against the taskbar).
        KSvg.FrameSvgItem {
            z: 1
            anchors.fill: parent
            imagePath: parent.imagePath
            prefix: "flyout"
            enabledBorders: ((overflow.borders & Qt.TopEdge) ? KSvg.FrameSvg.TopBorder : 0)
                | ((overflow.borders & Qt.BottomEdge) ? KSvg.FrameSvg.BottomBorder : 0)
                | ((overflow.borders & Qt.LeftEdge) ? KSvg.FrameSvg.LeftBorder : 0)
                | ((overflow.borders & Qt.RightEdge) ? KSvg.FrameSvg.RightBorder : 0)
        }

        HiddenItemsView {
            id: grid
            anchors.fill: parent
            Keys.onEscapePressed: systemTrayState.expanded = false
        }
    }
}
