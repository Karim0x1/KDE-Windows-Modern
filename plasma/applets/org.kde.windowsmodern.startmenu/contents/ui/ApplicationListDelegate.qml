/*
    SPDX-FileCopyrightText: 2024 Karim

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

import "win10"

/**
 * Row of the applications list (also used by the "recent additions" section).
 *
 * Shows the icon and the name of an entry, opens the Kicker action menu on
 * right click, and can be dragged to the favorites grid.
 */
Item {
    id: root

    // Injected by the view.
    readonly property int itemIndex: index
    // The ListView (null when the delegate is instantiated by a Repeater, for
    // the "recent additions" section).
    readonly property var view: ListView.view

    // Data of the row: the view's model item, or a plain object holding the
    // roles when the delegate is used outside of a view.
    property var itemModel: model

    // Kicker model and row to trigger. They default to the view and its row;
    // the "recent additions" rows point at the applications model instead,
    // because they are shortcuts into it.
    property var targetModel: root.view ? root.view.model : null
    property int targetIndex: itemIndex

    // Width used when the delegate is not managed by a view (Repeater case).
    property real rowWidth: 0

    // Wired by the list that instantiates the delegate.
    // function(row) returning the Kicker actions of a row, used when the row
    // data does not carry them (the "recent additions" rows).
    property var actionListProvider: null
    property var actionMenu: null
    property var favoritesModel: null
    property var dragSource: null
    property var plasmoid: null
    property bool dragEnabled: false
    // Whether the description of the application is shown under its name.
    property bool descriptionVisible: false
    property int rowIconSize: Kirigami.Units.iconSizes.smallMedium
    // Whether that description is elided (the row then shows it as a tooltip).
    readonly property alias descriptionTruncated: row.descriptionTruncated
    /** Whether the description tooltip must be shown (pointer over a too long description). */
    readonly property alias descriptionTooltipRequested: row.descriptionTooltipRequested

    readonly property bool hovered: mouseArea.containsMouse
    // Held down with the left button over the row (Windows 10 lets it go
    // when the pointer leaves).
    readonly property bool down: mouseArea.containsMouse && (mouseArea.pressedButtons & Qt.LeftButton)

    width: root.view ? root.view.width : root.rowWidth
    implicitHeight: Math.max(Kirigami.Units.gridUnit * 2, row.implicitHeight + Kirigami.Units.smallSpacing * 3)
    // Needed when the delegate is laid out by a positioner (the "recent
    // additions" section) instead of a view, which sets the height itself.
    height: implicitHeight

    function closeLauncher() {
        if (root.plasmoid && root.plasmoid.hideOnWindowDeactivate) {
            root.plasmoid.expanded = false;
        }
    }

    function activate() {
        if (root.targetModel && root.targetModel.trigger(root.targetIndex, "", null)) {
            closeLauncher();
        }
    }

    function openActionMenu(x, y) {
        if (!root.actionMenu) {
            return;
        }

        let actions = root.itemModel?.actionList ?? null;

        if (actions === null && root.actionListProvider !== null) {
            actions = root.actionListProvider(root.targetIndex);
        }

        root.actionMenu.openFor(root, root.targetModel, root.targetIndex, actions, root.favoritesModel, root.itemModel?.favoriteId ?? null, x, y);
    }

    function performDrag(handler) {
        if (!root.dragSource) {
            return;
        }

        if (!handler.active) {
            root.dragSource.Drag.active = false;
            root.dragSource.Drag.imageSource = "";
            root.dragSource.sourceItem = null;
            return;
        }

        row.iconItem.grabToImage((result) => {
            if (!handler.active || !root.dragSource) {
                return;
            }

            root.dragSource.sourceItem = root;
            root.dragSource.Drag.imageSource = result.url;
            root.dragSource.Drag.mimeData = {
                "text/uri-list": [String(root.itemModel?.url ?? "")]
            };
            root.dragSource.Drag.active = true;
        });
    }

    Style {
        id: w10Colors
    }

    // Windows 10's list highlight (win10/Style.qml), under the row: lit
    // while hovered, more while pressed.
    Rectangle {
        anchors.fill: parent
        visible: root.hovered
        color: root.down ? w10Colors.pressed : w10Colors.listHover
    }

    ApplicationRow {
        id: row

        anchors.fill: parent
        // Pressed, the icon and name shrink a little, as on Windows 10.
        scale: root.down ? 0.98 : 1
        displayName: root.itemModel?.display ?? ""
        description: root.itemModel?.description ?? ""
        descriptionVisible: root.descriptionVisible
        iconSize: root.rowIconSize
        hovered: mouseArea.containsMouse
        decoration: root.itemModel?.decoration ?? ""
    }

    // The description is elided when it does not fit the row: the tooltip then gives
    // it in full (a short description gets none). Attached to the delegate, like the
    // favourites' tooltip, so that it follows the same hover handling.
    PlasmaComponents.ToolTip.text: row.descriptionTooltipRequested ? row.description : ""
    PlasmaComponents.ToolTip.visible: row.descriptionTooltipRequested
    PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        onPressed: (mouse) => {
            if (mouse.button === Qt.RightButton) {
                root.openActionMenu(mouse.x, mouse.y);
            }
        }
        onClicked: (mouse) => {
            if (mouse.button !== Qt.LeftButton || dragHandler.active || touchDragHandler.active) {
                return;
            }

            root.activate();
        }
    }

    DragHandler {
        id: dragHandler

        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
        enabled: root.dragEnabled && root.dragSource !== null
        target: null // prevents the delegate from jumping around while dragging

        onActiveChanged: root.performDrag(this)
    }

    DragHandler {
        id: touchDragHandler

        acceptedDevices: PointerDevice.TouchScreen
        enabled: dragHandler.enabled
        target: null
        yAxis.enabled: false

        onActiveChanged: root.performDrag(this)
    }
}
