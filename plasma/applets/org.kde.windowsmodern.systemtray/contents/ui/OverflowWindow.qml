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
    // No shadow and no border, as on Windows 10: the grid is a flat square
    // on the taskbar. Plasma draws a popup's shadow only along the edges
    // its frame keeps, and sets those edges each time it places the
    // window: they are cleared again whenever it does. The theme's solid
    // frame, hidden, gives the square region KWin blurs behind the window.
    backgroundHints: PlasmaCore.PopupPlasmaWindow.SolidBackground
    removeBorderStrategy: Plasmoid.location === PlasmaCore.Types.Floating
        ? PlasmaCore.AppletPopup.AtScreenEdges
        : PlasmaCore.AppletPopup.AtScreenEdges | PlasmaCore.AppletPopup.AtPanelEdges
    function clearBorders(): void {
        if (overflow.borders !== 0) {
            overflow.borders = 0;
        }
    }
    onBordersChanged: Qt.callLater(clearBorders)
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
            Qt.callLater(clearBorders);
            requestActivate();
            grid.layout.forceActiveFocus();
            systemTrayState.oldVisualIndex = systemTrayState.newVisualIndex = -1;
        }
    }

    // Should Plasma still create its frame item, it stays hidden: the grid
    // covers the whole window.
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

        // The tray flyouts' 1 px border, on every side but the taskbar's
        // (the window's own borders are cleared above, for the shadow).
        KSvg.FrameSvgItem {
            readonly property int panelSide: {
                switch (Plasmoid.location) {
                case PlasmaCore.Types.TopEdge:
                    return KSvg.FrameSvg.TopBorder;
                case PlasmaCore.Types.LeftEdge:
                    return KSvg.FrameSvg.LeftBorder;
                case PlasmaCore.Types.RightEdge:
                    return KSvg.FrameSvg.RightBorder;
                case PlasmaCore.Types.BottomEdge:
                    return KSvg.FrameSvg.BottomBorder;
                default:
                    return 0;
                }
            }
            z: 1
            anchors.fill: parent
            imagePath: parent.imagePath
            prefix: "flyout"
            enabledBorders: KSvg.FrameSvg.AllBorders & ~panelSide
        }

        HiddenItemsView {
            id: grid
            anchors.fill: parent
            Keys.onEscapePressed: systemTrayState.expanded = false
        }
    }
}
