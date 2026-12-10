/*
    SPDX-FileCopyrightText: 2026 Jeysef
    SPDX-FileCopyrightText: 2026 Windows Modern contributors

    SPDX-License-Identifier: GPL-3.0-or-later

    The Start button: opens and closes the applet's popup (the launcher).
*/

import QtQuick
import QtQuick.Layouts

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

Item {
    id: root

    // The PlasmoidItem (main.qml), whose `expanded` the button toggles.
    required property var launcher

    readonly property var screenGeometry: Plasmoid.screenGeometry
    readonly property bool inPanel: (Plasmoid.location == PlasmaCore.Types.TopEdge
                                     || Plasmoid.location == PlasmaCore.Types.RightEdge
                                     || Plasmoid.location == PlasmaCore.Types.BottomEdge
                                     || Plasmoid.location == PlasmaCore.Types.LeftEdge)
    readonly property bool vertical: (Plasmoid.formFactor == PlasmaCore.Types.Vertical)

    // Expose the button to screen readers and accessibility tools: without
    // these the Start button is absent from the accessibility tree.
    Accessible.role: Accessible.Button
    Accessible.name: i18nc("@action:button the Start menu button", "Start")
    Accessible.description: i18nc("@info:tooltip", "Open the Start menu")
    Accessible.onPressAction: root.launcher.expanded = !root.launcher.expanded

    // Windows 10's logo is 16 px (Windows 10 VM, 100%), drawn on whole
    // pixels so it stays sharp: the icon theme's start-here is that logo
    // pixel for pixel. Outside a panel it fills the button.
    // Windows 10's button is the screen's first 48 px along the taskbar
    // (VM, 100%). The panel leaves a margin before its first applet: the
    // button is drawn into it and the applet takes the rest of the 48 px.
    // It keeps at least half of them: the panel hands the margin's pointer
    // events to a pixel inside its own padding, which can exceed the
    // margin (as at Show Desktop's end of the panel).
    readonly property int buttonLength: 48
    property real edgeGap: 0
    // Where the button sits in its window, to put the logo on whole device
    // pixels (fractional scaling).
    property point sceneOrigin: Qt.point(0, 0)
    function snapX(x) {
        const d = buttonIcon.dpr;
        return Math.round((root.sceneOrigin.x + x) * d) / d - root.sceneOrigin.x;
    }
    function snapY(y) {
        const d = buttonIcon.dpr;
        return Math.round((root.sceneOrigin.y + y) * d) / d - root.sceneOrigin.y;
    }
    readonly property int length: Math.max(root.buttonLength / 2, root.buttonLength - Math.round(root.edgeGap))

    // Distance from the panel window's start (the screen's edge) to the
    // applet, when nothing comes before it (else 0), measured whenever
    // something may have moved it.
    function updateEdgeGap() {
        root.sceneOrigin = root.mapToItem(null, 0, 0);
        if (!root.inPanel || !root.Window.window) {
            root.edgeGap = 0;
            return;
        }
        const start = root.mapToItem(null, 0, 0);
        const gap = root.vertical ? start.y : start.x;
        root.edgeGap = gap > 0 && gap < root.buttonLength / 2 ? gap : 0;
    }
    onXChanged: Qt.callLater(updateEdgeGap)
    onYChanged: Qt.callLater(updateEdgeGap)
    onWidthChanged: Qt.callLater(updateEdgeGap)
    onHeightChanged: Qt.callLater(updateEdgeGap)
    Component.onCompleted: Qt.callLater(updateEdgeGap)
    Connections {
        target: root.parent
        function onXChanged() { Qt.callLater(root.updateEdgeGap); }
        function onYChanged() { Qt.callLater(root.updateEdgeGap); }
    }

    Layout.minimumWidth: root.vertical ? -1 : root.length
    Layout.preferredWidth: root.vertical ? -1 : root.length
    Layout.maximumWidth: root.vertical ? -1 : root.length
    Layout.minimumHeight: root.vertical ? root.length : -1
    Layout.preferredHeight: root.vertical ? root.length : -1
    Layout.maximumHeight: root.vertical ? root.length : -1

    // The button as drawn: the applet and the margin before it.
    readonly property rect drawn: root.vertical
        ? Qt.rect(0, -root.edgeGap, root.width, root.height + root.edgeGap)
        : Qt.rect(-root.edgeGap, 0, root.width + root.edgeGap, root.height)

    readonly property int startIconSize: inPanel ? Kirigami.Units.iconSizes.small : Math.min(width, height)

    // Windows 10 (VM, 2026-12-06): the whole button is lit, edge to edge,
    // while hovered or Start is open (white 9.6% on the dark taskbar) and
    // less while held (6.3%). The logo turns the accent's lighter shade while hovered
    // (#429CE3 for #0078D7: 26% white) and the accent while held.
    readonly property bool hovered: mouseArea.containsMouse
    readonly property bool held: mouseArea.pressed && mouseArea.containsMouse
    readonly property color panelText: Kirigami.Theme.textColor
    readonly property color accent: Kirigami.Theme.highlightColor

    // Plasma marks an open applet with the theme's active-tab frame (a blue
    // line); Windows 10 marks nothing.
    readonly property Item appletWrapper: {
        for (let item = root.parent; item; item = item.parent) {
            if (item.expandedFeedback !== undefined) {
                return item;
            }
        }
        return null;
    }
    Binding {
        target: root.appletWrapper ? root.appletWrapper.expandedFeedback : null
        when: target !== null
        property: "visible"
        value: false
    }

    Rectangle {
        x: root.drawn.x
        y: root.drawn.y
        width: root.drawn.width
        height: root.drawn.height
        visible: root.inPanel && (root.hovered || root.launcher.expanded)
        color: Qt.rgba(root.panelText.r, root.panelText.g, root.panelText.b, root.held ? 0.063 : 0.096)
    }

    // StartLogo.qml: the icon at 100%, drawn in device pixels when scaled.
    StartLogo {
        id: buttonIcon

        x: root.snapX(root.drawn.x + (root.drawn.width - width) / 2)
        y: root.snapY(root.drawn.y + (root.drawn.height - height) / 2)
        width: root.inPanel ? implicitWidth : root.startIconSize
        height: root.inPanel ? implicitHeight : root.startIconSize
        source: Plasmoid.icon
        // The logo is one colour: drawn in the state's colour.
        isMask: root.inPanel
        color: root.held ? root.accent
             : root.hovered ? Qt.tint(root.accent, Qt.rgba(1, 1, 1, 0.26))
             : root.panelText
    }

    MouseArea {
        id: mouseArea

        // The margin too: the panel hands its events to the applet.
        x: root.drawn.x
        y: root.drawn.y
        width: root.drawn.width
        height: root.drawn.height
        hoverEnabled: true

        // Pressing the button takes the focus from the open menu, which
        // closes it: remember whether it was open, or the click reopens it.
        property bool wasExpanded: false
        onPressed: wasExpanded = root.launcher.expanded
        onClicked: root.launcher.expanded = !wasExpanded
    }
}
