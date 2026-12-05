/*
    SPDX-FileCopyrightText: 2016 Marco Martin <mart@kde.org>
    SPDX-FileCopyrightText: 2020 Konrad Materka <materka@gmail.com>
    SPDX-FileCopyrightText: 2020 Nate Graham <nate@kde.org>

    SPDX-License-Identifier: LGPL-2.0-or-later
*/
pragma ComponentBehavior: Bound

import QtQuick

import org.kde.plasma.plasmoid

// Windows 10's hidden icons, measured at 100%: icons centred in 40 px
// cells (16 px glyphs there; ours 22 px, as on the taskbar: main.qml), filled left to right and top to bottom, on a flat square
// with no border or padding (three icons: 2 x 2 cells, 80 x 80 px; five:
// 3 x 2, 120 x 80 px).
// The grid stays near square as icons are added: as many columns as the
// square root of the count, rounded up.
Item {
    id: hiddenTasksView

    property alias layout: hiddenTasks

    readonly property int cellSize: 40
    readonly property int columns: Math.max(1, Math.ceil(Math.sqrt(hiddenTasks.count)))
    readonly property int rows: Math.max(1, Math.ceil(hiddenTasks.count / columns))

    implicitWidth: columns * cellSize
    implicitHeight: rows * cellSize

    GridView {
        id: hiddenTasks

        anchors.fill: parent
        interactive: false
        cellWidth: hiddenTasksView.cellSize
        cellHeight: hiddenTasksView.cellSize

        // A cell is lit by the pointer, or by the keyboard once it is used:
        // the first cell takes focus when the flyout opens, but is not lit
        // until a key moves or uses it.
        property bool keyboardActive: false
        Keys.onPressed: event => {
            keyboardActive = true;
            event.accepted = false;
        }

        currentIndex: -1
        highlight: null
        highlightMoveDuration: 0

        pixelAligned: true

        readonly property int itemCount: model.count

        model: root.hiddenModel
        delegate: ItemLoader {
            width: hiddenTasks.cellWidth
            height: hiddenTasks.cellHeight
            Accessible.role: Accessible.ListItem
        }

        keyNavigationEnabled: true
        activeFocusOnTab: true

        KeyNavigation.up: hiddenTasksView.KeyNavigation.up

        onActiveFocusChanged: {
            if (activeFocus && currentIndex === -1) {
                keyboardActive = false
                currentIndex = 0
            } else if (!activeFocus && currentIndex >= 0) {
                currentIndex = -1
            }
        }
    }
}
