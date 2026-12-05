/*
    SPDX-FileCopyrightText: 2026 Jeysef
    SPDX-FileCopyrightText: 2026 Windows Modern contributors

    SPDX-License-Identifier: GPL-3.0-or-later

    The Start button: opens and closes the applet's popup (the launcher).
*/

import QtQuick

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.ksvg as KSvg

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

    // The Start logo follows the task icons' size instead of snapping on its
    // own: Icon Tasks draws icons at the standard size that fits the cell
    // minus tasks.svg's 2+2 px margins (22 px up to a 35 px panel, 32 px
    // from 36 px), while a cell-filling Start icon stayed at 32 px up to a
    // 47 px panel and looked too small in between. ×1.48 keeps the logo
    // (63 % of its canvas) about 10 % larger than app art (≈85 %), which is
    // exactly today's look at 34 and 48 px (docs/STYLE.md).
    readonly property int cellThickness: vertical ? width : height
    readonly property int taskIconSize: Kirigami.Units.iconSizes.roundedIconSize(Math.max(0, cellThickness - 4))
    readonly property int startIconSize: inPanel ? Math.min(cellThickness, Math.round(taskIconSize * 1.48))
                                                 : Math.min(width, height)

    // Hover (and open menu) tile: the taskbar's own tile without a bar
    // (tasks.svg "launcher-hover", as for a pinned app), for the panel edge.
    readonly property string edgePrefix: {
        switch (Plasmoid.location) {
        case PlasmaCore.Types.TopEdge: return "north-";
        case PlasmaCore.Types.LeftEdge: return "west-";
        case PlasmaCore.Types.RightEdge: return "east-";
        default: return "";
        }
    }

    // Plasma marks an open applet with the theme's active-tab frame (a blue
    // line); Windows 10 only keeps the button lit (the hover tile).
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

    KSvg.FrameSvgItem {
        id: hoverTile
        anchors.fill: parent
        imagePath: "widgets/tasks"
        prefix: [root.edgePrefix + "launcher-hover", "launcher-hover", root.edgePrefix + "hover", "hover"]
        visible: root.inPanel && (mouseArea.containsMouse || root.launcher.expanded)
    }

    Kirigami.Icon {
        id: buttonIcon

        anchors.centerIn: parent
        width: root.startIconSize
        height: root.startIconSize
        roundToIconSize: false
        source: Plasmoid.icon
        // Windows 10 does not lighten the logo on hover (the tile shows it);
        // pressing shrinks it slightly, like the other taskbar buttons.
        active: false
        scale: mouseArea.pressed ? 0.9 : 1
        Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration } }
        smooth: true
    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        hoverEnabled: true

        // Pressing the button takes the focus from the open menu, which
        // closes it: remember whether it was open, or the click reopens it.
        property bool wasExpanded: false
        onPressed: wasExpanded = root.launcher.expanded
        onClicked: root.launcher.expanded = !wasExpanded
    }
}
