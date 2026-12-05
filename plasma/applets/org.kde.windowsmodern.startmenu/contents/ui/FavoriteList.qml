/*
    SPDX-FileCopyrightText: 2024 Karim

    SPDX-License-Identifier: GPL-2.0-or-later

    Drag & drop reordering adapted from
    plasma-desktop/applets/kickoff/contents/ui/KickoffDropArea.qml
    (SPDX-FileCopyrightText: 2021 Noah Davis <noahadvs@gmail.com>).
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras

/**
 * Favorites grid.
 *
 * - Favorites can be reordered by dragging them around (live reordering, with
 *   an undo when the drag ends outside of the grid).
 * - Applications dragged from the applications list can be dropped on the grid
 *   to be added to the favorites.
 * - Right clicking an entry opens the Kicker action menu.
 */
PlasmaComponents.ScrollView {
    id: root

    // Kicker favorites model (Kicker.KAStatsFavoritesModel).
    property var favoritesModel: null
    // Shared AppActionMenu instance (owned by main.qml).
    property var actionMenu: null
    // Shared drag source item (owned by main.qml).
    property var dragSource: null
    // The PlasmoidItem, used to close the popup once an app was launched.
    property var plasmoid: null
    property bool dragEnabled: false

    // Reactive metrics: everything scales with the icon size / font metrics.
    property int cellSize: Kirigami.Units.iconSizes.large
    property int cellSpacing: Kirigami.Units.smallSpacing
    property int gridMargins: Kirigami.Units.largeSpacing * 2
    // Target width of the whole grid: the number of columns follows the cell size,
    // so that a bigger icon size does not make the launcher wider.
    property int targetWidth: Kirigami.Units.gridUnit * 14
    // Whether each favorite also shows its name under the icon. This is a setting of
    // its own (contents/config/main.xml): it does not depend on the icon size.
    readonly property int preferredColumns: Math.max(2, Math.round(root.targetWidth / root.cellSize))

    // The underlying GridView (used for tests/inspection, like `view` in the
    // other list components).
    readonly property alias gridView: gridView

    // Height of a cell: the icon square, plus room for the name when it is shown, so
    // that the setting works with every icon size (a small cell is 48 px, which is
    // not enough for an icon and a two line name).
    // Cells are square: the name is drawn inside the tile, so nothing has to be
    // reserved below it.
    readonly property real cellHeight: cellSize

    readonly property real preferredColumnWidth: cellSize * preferredColumns + gridMargins * 2
    readonly property real minimumColumnWidth: cellSize + gridMargins * 2

    GridView {
        id: gridView

        anchors.fill: parent
        anchors.margins: root.gridMargins
        cellWidth: root.cellSize
        cellHeight: root.cellHeight
        currentIndex: -1
        model: root.favoritesModel
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        highlightFollowsCurrentItem: false

        property int hoveredIndex: -1
        property int dropTargetIndex: -1

        move: favoriteMoveTransition
        moveDisplaced: favoriteMoveTransition

        Transition {
            id: favoriteMoveTransition

            NumberAnimation {
                duration: Kirigami.Units.shortDuration
                properties: "x,y"
                easing.type: Easing.OutCubic
            }
        }

        delegate: Item {
            id: favoriteDelegate

            readonly property int itemIndex: index
            readonly property var itemModel: model
            readonly property Flickable view: gridView
            readonly property bool isDropTarget: dropArea.containsDrag && gridView.dropTargetIndex === favoriteDelegate.itemIndex

            width: gridView.cellWidth - root.cellSpacing
            height: gridView.cellHeight - root.cellSpacing
            // Room taken by the name: the icon is centered in what is left.
            readonly property real labelHeight: favoriteLabel.visible ? favoriteLabel.implicitHeight + Kirigami.Units.smallSpacing : 0
            // The tile is a square, and so is the cell.
            readonly property real tileSide: width
            // The icon does *not* follow the tile size: it keeps the size it has in
            // the smallest tile (Kirigami.Units.iconSizes.large is that smallest
            // cell), like the Windows 10 start menu tiles.
            readonly property real iconSize: Kirigami.Units.iconSizes.large - Kirigami.Units.smallSpacing * 2
            // The smallest tile has no room for both the fixed size icon and the
            // name: like the Windows 10 start menu, it shows the icon only.
            // No setting for this: the size decides. The two smaller tiles have no
            // room for both the fixed size icon and a name (as in Windows 10, whose
            // small tiles show the icon only), so the name appears on the largest
            // tile only.
            readonly property bool labelVisible: root.cellSize >= Kirigami.Units.iconSizes.enormous

            function closeLauncher() {
                if (root.plasmoid && root.plasmoid.hideOnWindowDeactivate) {
                    root.plasmoid.expanded = false;
                }
            }

            function activate() {
                if (gridView.model && gridView.model.trigger(favoriteDelegate.itemIndex, "", null)) {
                    closeLauncher();
                }
            }

            function openActionMenu(x, y) {
                if (!root.actionMenu) {
                    return;
                }

                root.actionMenu.openFor(favoriteDelegate, gridView.model, favoriteDelegate.itemIndex, favoriteDelegate.itemModel?.actionList ?? null, root.favoritesModel, favoriteDelegate.itemModel?.favoriteId ?? null, x, y);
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

                icon.grabToImage((result) => {
                    if (!handler.active || !root.dragSource) {
                        return;
                    }

                    root.dragSource.sourceItem = favoriteDelegate;
                    root.dragSource.Drag.imageSource = result.url;
                    root.dragSource.Drag.mimeData = {
                        "text/uri-list": [String(favoriteDelegate.itemModel?.url ?? "")]
                    };
                    root.dragSource.Drag.active = true;
                });
            }

            // The square tile: same width as the cell, and exactly as tall.
            Rectangle {
                id: tile

                anchors.fill: parent
                width: favoriteDelegate.tileSide
                height: favoriteDelegate.tileSide
                color: Qt.rgba(64, 64, 64, 0.1)
                border.color: (dragHandler.active || favoriteDelegate.isDropTarget) ? Kirigami.Theme.highlightColor : "#aaaaaa"
                border.width: (mouseArea.containsMouse || dragHandler.active || favoriteDelegate.isDropTarget) ? 2 : 0

                Kirigami.Icon {
                    id: icon

                    anchors.centerIn: parent
                    width: favoriteDelegate.iconSize
                    height: width
                    animated: false
                    selected: false
                    source: favoriteDelegate.itemModel?.decoration ?? ""
                }
            }

            PlasmaComponents.Label {
                id: favoriteLabel

                anchors.left: tile.left
                anchors.right: tile.right
                anchors.bottom: tile.bottom
                anchors.margins: Kirigami.Units.smallSpacing
                visible: favoriteDelegate.labelVisible
                text: favoriteDelegate.itemModel?.display ?? ""
                horizontalAlignment: Text.AlignLeft
                elide: Text.ElideRight
                wrapMode: Text.Wrap
                maximumLineCount: 2
                font: Kirigami.Theme.smallFont
            }

            PlasmaComponents.ToolTip.visible: mouseArea.containsMouse && PlasmaComponents.ToolTip.text.length > 0
            PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay
            PlasmaComponents.ToolTip.text: favoriteDelegate.itemModel?.display ?? ""

            MouseArea {
                id: mouseArea

                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton

                onEntered: gridView.hoveredIndex = favoriteDelegate.itemIndex
                onExited: gridView.hoveredIndex = -1
                onPressed: (mouse) => {
                    if (mouse.button === Qt.RightButton) {
                        favoriteDelegate.openActionMenu(mouse.x, mouse.y);
                    }
                }
                onClicked: (mouse) => {
                    if (mouse.button !== Qt.LeftButton || dragHandler.active || touchDragHandler.active) {
                        return;
                    }

                    favoriteDelegate.activate();
                }
            }

            DragHandler {
                id: dragHandler

                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
                enabled: root.dragEnabled && root.dragSource !== null
                target: null

                onActiveChanged: favoriteDelegate.performDrag(this)
            }

            DragHandler {
                id: touchDragHandler

                acceptedDevices: PointerDevice.TouchScreen
                enabled: dragHandler.enabled
                target: null
                yAxis.enabled: false

                onActiveChanged: favoriteDelegate.performDrag(this)
            }

            // Not using GridView's own highlight to do the tracking ourself.
            // It prevents scrolling to the item when hovering.
            PlasmaExtras.Highlight {
                anchors.fill: parent
                hovered: gridView.hoveredIndex === favoriteDelegate.itemIndex
            }
        }

        DropArea {
            id: dropArea

            anchors.fill: parent
            enabled: root.dragEnabled

            // Index swaps performed during this drag, so that they can be undone
            // when the drag ends outside of the grid.
            property var dragMoves: []
            property bool dropped: false

            onEntered: {
                dropArea.dragMoves = [];
                dropArea.dropped = false;
            }
            onPositionChanged: (drag) => {
                if (drag.source !== root.dragSource) {
                    return;
                }

                const source = root.dragSource.sourceItem;

                if (source === null) {
                    return;
                }

                const pos = mapToItem(gridView.contentItem, drag.x, drag.y);
                const targetIndex = gridView.indexAt(pos.x, pos.y);
                gridView.dropTargetIndex = targetIndex;

                if (source.view === gridView && !gridView.move.running && !gridView.moveDisplaced.running) {
                    if (targetIndex >= 0 && targetIndex !== source.itemIndex) {
                        dropArea.dragMoves.push([source.itemIndex, targetIndex]);
                        gridView.model.moveRow(source.itemIndex, targetIndex);
                        // The item index changes right after the move, so the
                        // current index can be set to it directly.
                        gridView.currentIndex = source.itemIndex;
                    }
                }

                drag.accept(Qt.MoveAction);
            }
            onExited: {
                gridView.dropTargetIndex = -1;

                if (dropArea.dropped) {
                    dropArea.dropped = false;
                    return;
                }

                // Drag ended outside of the grid: restore the original order.
                while (dropArea.dragMoves.length > 0) {
                    const [start, end] = dropArea.dragMoves.pop();
                    gridView.model.moveRow(end, start);
                }

                gridView.currentIndex = -1;
            }
            onDropped: (drag) => {
                dropArea.dropped = true;
                gridView.dropTargetIndex = -1;

                const source = drag.source === root.dragSource ? root.dragSource.sourceItem : null;

                if (source !== null && source.view === gridView) {
                    // Reordering already happened while dragging.
                    return;
                }

                if (!drag.hasUrls || !gridView.model || !gridView.model.addFavoriteTo) {
                    return;
                }

                const pos = mapToItem(gridView.contentItem, drag.x, drag.y);
                let targetIndex = gridView.indexAt(pos.x, pos.y);
                const urls = drag.urls;

                for (let i = 0; i < urls.length; ++i) {
                    if (targetIndex >= 0) {
                        gridView.model.addFavoriteTo(String(urls[i]), ":current", targetIndex);
                        targetIndex += 1;
                    } else {
                        gridView.model.addFavoriteTo(String(urls[i]), ":current");
                    }
                }

                drag.accept(Qt.MoveAction);
            }
        }

        Connections {
            target: root.plasmoid

            function onExpandedChanged() {
                if (!root.plasmoid.expanded) {
                    gridView.hoveredIndex = -1;
                    gridView.dropTargetIndex = -1;
                    gridView.currentIndex = -1;
                    gridView.positionViewAtBeginning();
                }
            }
        }
    }
}
