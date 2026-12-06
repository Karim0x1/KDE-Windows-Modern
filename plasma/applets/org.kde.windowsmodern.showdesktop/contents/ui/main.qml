/*
    SPDX-FileCopyrightText: 2014 Ashish Madeti <ashishmadeti@gmail.com>
    SPDX-FileCopyrightText: 2016 Kai Uwe Broulik <kde@privatebroulik.de>
    SPDX-FileCopyrightText: 2019 Chris Holland <zrenfire@gmail.com>
    SPDX-FileCopyrightText: 2022 ivan (@ratijas) tkachenko <me@ratijas.tk>

    SPDX-License-Identifier: GPL-2.0-or-later

    Windows 10's Show desktop button, the sliver at the end of the taskbar
    (measured in a Windows 10 VM at 100%): 5 px wide, a 1 px line the
    taskbar's full height on its left, and the 4 px beside it lit while
    the pointer is over it. Clicking minimizes every window; the next click
    restores them (MinimizeAllController.qml). No peek, no tooltip.

    Simplified fork of org.kde.plasma.win7showdesktop.
*/

import QtQuick
import QtQuick.Window
import QtQuick.Layouts

import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation

    Plasmoid.icon: "user-desktop"
    Plasmoid.title: i18ndc("plasma_applet_org.kde.plasma.showdesktop", "@action:button", "Show desktop")
    Plasmoid.onActivated: controller.toggle()

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.constraintHints: Plasmoid.CanFillArea

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property int size: Math.max(1, Plasmoid.configuration.size)

    // The panel leaves a margin after its last applet. The button is the
    // screen's last `size` pixels, as on Windows 10: it is drawn into that
    // margin. The applet still takes its full `size`: the panel hands the
    // margin's pointer events to a pixel a few pixels inside it (its own
    // padding, which can exceed the margin: 12 against 10 in a 46 px
    // panel), and a narrower applet misses them all.
    property real edgeGap: 0
    readonly property int length: size

    // Distance from the applet's end to the panel window's end (the
    // screen's edge), measured whenever something may have moved it.
    function updateEdgeGap() {
        const win = Window.window;
        if (!win) {
            return;
        }
        const end = root.mapToItem(null, root.width, root.height);
        root.edgeGap = Math.max(0, vertical ? win.height - end.y : win.width - end.x);
    }
    onWidthChanged: Qt.callLater(updateEdgeGap)
    onHeightChanged: Qt.callLater(updateEdgeGap)
    onXChanged: Qt.callLater(updateEdgeGap)
    onYChanged: Qt.callLater(updateEdgeGap)
    Component.onCompleted: Qt.callLater(updateEdgeGap)
    Connections {
        target: root.parent
        function onXChanged() { Qt.callLater(root.updateEdgeGap); }
        function onYChanged() { Qt.callLater(root.updateEdgeGap); }
        function onWidthChanged() { Qt.callLater(root.updateEdgeGap); }
        function onHeightChanged() { Qt.callLater(root.updateEdgeGap); }
    }
    Connections {
        target: root.Window.window
        function onWidthChanged() { Qt.callLater(root.updateEdgeGap); }
        function onHeightChanged() { Qt.callLater(root.updateEdgeGap); }
    }

    Layout.minimumWidth: vertical ? Kirigami.Units.iconSizes.medium : length
    Layout.minimumHeight: vertical ? length : Kirigami.Units.iconSizes.medium
    Layout.maximumWidth: Layout.minimumWidth
    Layout.maximumHeight: Layout.minimumHeight
    Layout.preferredWidth: Layout.minimumWidth
    Layout.preferredHeight: Layout.minimumHeight

    // The taskbar's colour scheme decides between Windows 10's dark and
    // light taskbar colours.
    readonly property bool isDark: {
        const bg = Kirigami.Theme.backgroundColor;
        return (bg.r * 0.299 + bg.g * 0.587 + bg.b * 0.114) < 0.5;
    }
    // Over Windows 10's taskbar (#101010 dark, #EEEEEE light) these give
    // the measured line (#707070 / #BEBEBE) and hover (#272727 / #F5F5F5).
    readonly property color lineColor: isDark ? Qt.rgba(1, 1, 1, 0.40) : Qt.rgba(0, 0, 0, 0.20)
    readonly property color hoverColor: isDark ? Qt.rgba(1, 1, 1, 0.098) : Qt.rgba(1, 1, 1, 0.41)

    MinimizeAllController {
        id: controller
    }

    // Where the button is drawn, from the applet's start: its line, then
    // the rest to the screen's edge.
    readonly property real lineOffset: Math.max(0, (vertical ? height : width) + edgeGap - size)

    // The click area: the applet and the panel's margin after it. Plasma
    // delivers no pointer events past an applet's bounds; the panel moves
    // events from its margin onto the applet instead (see `length`), so the
    // screen's last pixel reaches this applet (Fitts' law), as on Windows 10.
    MouseArea {
        id: mouseArea
        x: 0
        y: 0
        width: root.vertical ? root.width : Math.max(root.width, root.width + root.edgeGap)
        height: root.vertical ? Math.max(root.height, root.height + root.edgeGap) : root.height

        activeFocusOnTab: true
        hoverEnabled: true

        onClicked: Plasmoid.activated()

        Keys.onPressed: event => {
            switch (event.key) {
            case Qt.Key_Space:
            case Qt.Key_Enter:
            case Qt.Key_Return:
            case Qt.Key_Select:
                Plasmoid.activated();
                event.accepted = true;
                break;
            }
        }

        Accessible.name: Plasmoid.title
        Accessible.role: Accessible.Button
        Accessible.onPressAction: Plasmoid.activated()

        // Hovering a drag over the button shows the desktop, to drop there.
        DropArea {
            anchors.fill: parent
            onEntered: activateTimer.start()
            onExited: activateTimer.stop()
        }

        Timer {
            id: activateTimer
            interval: 250
            onTriggered: Plasmoid.activated()
        }

        // The line, on the side facing the tray.
        Rectangle {
            id: line
            x: root.vertical ? 0 : root.lineOffset
            y: root.vertical ? root.lineOffset : 0
            width: root.vertical ? parent.width : 1
            height: root.vertical ? 1 : parent.height
            color: root.lineColor
        }

        // Lit beside the line while hovered, pressed or focused; the line
        // itself stays as it is.
        Rectangle {
            anchors {
                fill: parent
                leftMargin: root.vertical ? 0 : root.lineOffset + 1
                topMargin: root.vertical ? root.lineOffset + 1 : 0
            }
            color: root.hoverColor
            visible: mouseArea.containsMouse || mouseArea.containsPress || mouseArea.activeFocus
        }

        Kirigami.Icon {
            anchors.fill: parent
            visible: Plasmoid.containment.corona.editMode
            source: Plasmoid.icon
        }
    }
}
