/*
    SPDX-FileCopyrightText: 2026 Windows Modern contributors

    SPDX-License-Identifier: GPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Window

import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.ksvg as KSvg

// Windows 10's jump list (the taskbar's right-click menu), measured in a
// Windows 10 VM at 100%: 256 px wide, flat, against the taskbar, with a
// 1 px translucent border on the sides away from the taskbar and the
// screen's edges. Two sections, each padded 7 px top and bottom:
//  - the list (pinned and recent items, an app's own actions): lighter,
//    grey 12 px headers on 30 px rows;
//  - the tasks (the app, pin/unpin, close): the taskbar's own colour.
// Rows are 32 px: a 16 px icon at x 13, 12 px text from x 42 on a
// baseline 21 px down (22 for headers); a hovered row is lit 1 px
// inside its slot, a pressed one more (lighter in dark mode, darker in
// light) and shrunk to 248 px. Here icons and text are a little larger (iconSize,
// fontSize), as the user prefers.
// docs/STYLE.md has the colours. Also used for submenus, which open to
// the side and leave keyboard focus with the menu that opened them.
PlasmaCore.PopupPlasmaWindow {
    id: jumpList

    // [{style: "list" | "tasks", rows: [row]}], a row being
    // {header: true, text} or {text, icon, iconMask, enabled, checked,
    // submenu: () => sections, trigger: () => void}. icon is an icon name
    // or a QIcon; checked is true/false for checkable rows.
    property var sections: []
    // The menu this one is a submenu of, and its open submenu.
    property JumpListWindow parentList: null
    property JumpListWindow childList: null

    // Runs a row's action, then closes the menu and its submenus.
    signal finished()

    readonly property int contentWidth: 256
    readonly property int sectionPadding: 7
    readonly property int rowHeight: 32
    readonly property int headerHeight: 30
    readonly property int textBaseline: 21
    readonly property int headerBaseline: 22
    // A little larger than Windows 10's 16 px icons and 12 px text.
    readonly property int iconSize: 22
    readonly property int fontSize: 14
    readonly property int textLeft: 14 + iconSize + 14

    // Colours, measured in both modes (Windows 10's "transparency effects"
    // off; Plasma's theme decides light or dark, as for the taskbar).
    readonly property bool isDark: {
        const bg = Kirigami.Theme.backgroundColor;
        return (bg.r * 0.299 + bg.g * 0.587 + bg.b * 0.114) < 0.5;
    }
    // The backgrounds come from the theme ("jump-list" and
    // "jump-list-tasks" in widgets/windowsmodern-surfaces.svg: #1F1F1F /
    // #D5D5D5 and #101010 / #E4E4E4 when opaque) and follow the panel's
    // opacity, as every popup of a panel applet does: solid/ while the
    // panel is opaque, else translucent while KWin's Blur effect is on.
    readonly property string surfacesPath: (Plasmoid.containmentDisplayHints & PlasmaCore.Types.ContainmentPrefersOpaqueBackground)
        ? "solid/widgets/windowsmodern-surfaces" : "widgets/windowsmodern-surfaces"
    // A hovered row: white over the background, the share that gives
    // Windows 10's hover colour over the opaque one (list #353535 /
    // #EEEEEE, tasks #272727 / #F4F4F4), and lightens a translucent one
    // alike.
    readonly property color listHoverColor: Qt.rgba(1, 1, 1, isDark ? 0.098 : 0.595)
    readonly property color tasksHoverColor: Qt.rgba(1, 1, 1, isDark ? 0.096 : 0.593)
    // A pressed row, either section: lighter than hovered in dark mode,
    // darker in light (list #4C4C4C / #E6E6E6, tasks #404040 / #EFEFEF).
    readonly property color pressedColor: Qt.rgba(1, 1, 1, isDark ? 0.20 : 0.41)
    readonly property color textColor: isDark ? "#FFFFFF" : "#000000"
    readonly property color headerColor: isDark ? "#A5A5A5" : "#555555"
    // Not measured (Windows 10 greys out a row it cannot run).
    readonly property color disabledColor: isDark ? "#6D6D6D" : "#8A8A8A"

    // Rows, flattened, with where each one starts.
    readonly property var layoutRows: {
        const result = [];
        let y = 0;
        for (const section of sections) {
            if (section.rows.length === 0) {
                continue;
            }
            y += sectionPadding;
            for (const row of section.rows) {
                const height = row.header ? headerHeight : rowHeight;
                result.push({ row, style: section.style, y, height });
                y += height;
            }
            y += sectionPadding;
        }
        return result;
    }
    readonly property int naturalHeight: {
        const last = layoutRows[layoutRows.length - 1];
        return last ? last.y + last.height + sectionPadding : 0;
    }
    // Long menus scroll rather than leave the screen.
    readonly property int maximumHeight: Screen.height - 120
    readonly property int bodyHeight: Math.min(naturalHeight, maximumHeight)

    // A border only where the frame has one: Plasma drops it against the
    // taskbar and the screen's edges (removeBorderStrategy).
    // The frame's edges depend on where the window lands, which depends
    // on its size: taken once it is placed, not bound.
    property int borderEdges: Qt.LeftEdge | Qt.RightEdge | Qt.TopEdge | Qt.BottomEdge
    function takeBorders(): void {
        Qt.callLater(() => jumpList.borderEdges = jumpList.borders);
    }
    onBordersChanged: takeBorders()
    // A jump list on a panel always sits on it: never a border on that
    // side. Plasma's value can still claim one there: a menu opened while
    // the previous one was still up was first placed with the old one in
    // the way and kept a line between it and the taskbar.
    readonly property int panelSide: {
        if (parentList || margin > 0 || Plasmoid.location === PlasmaCore.Types.Floating) {
            return 0;
        }
        switch (popupDirection) {
        case Qt.BottomEdge:
            return Qt.TopEdge;
        case Qt.RightEdge:
            return Qt.LeftEdge;
        case Qt.LeftEdge:
            return Qt.RightEdge;
        default:
            return Qt.BottomEdge;
        }
    }
    readonly property int frameEdges: borderEdges & ~panelSide
    readonly property int borderLeft: (frameEdges & Qt.LeftEdge) ? 1 : 0
    readonly property int borderRight: (frameEdges & Qt.RightEdge) ? 1 : 0
    readonly property int borderTop: (frameEdges & Qt.TopEdge) ? 1 : 0
    readonly property int borderBottom: (frameEdges & Qt.BottomEdge) ? 1 : 0

    // The window's size: the body and its borders; mainItem asks for the
    // same minus the frame's padding. Plasma also resizes the window
    // itself (as its borders drop against the screen's edge), which leaves
    // these bindings' values unchanged, so they never applied again: a
    // menu opened while another was up kept a width a column too wide (a
    // see-through column and a thick right border). Any other size is put
    // back once Plasma is done.
    readonly property int windowWidth: contentWidth + borderLeft + borderRight
    readonly property int windowHeight: bodyHeight + borderTop + borderBottom
    width: windowWidth
    height: windowHeight
    function keepSize(): void {
        Qt.callLater(() => {
            if (jumpList.width !== jumpList.windowWidth) {
                jumpList.width = Qt.binding(() => jumpList.windowWidth);
            }
            if (jumpList.height !== jumpList.windowHeight) {
                jumpList.height = Qt.binding(() => jumpList.windowHeight);
            }
        });
    }
    onWidthChanged: keepSize()
    onHeightChanged: keepSize()

    animated: true
    // The theme's solid frame, whose mask (the region KWin blurs behind
    // the window) is square: the other frames' masks have Windows 11's
    // rounded corners, and the square border showed the desktop blurred
    // along its edges but sharp in its corners.
    backgroundHints: PlasmaCore.PopupPlasmaWindow.SolidBackground
    removeBorderStrategy: parentList
        ? PlasmaCore.AppletPopup.AtScreenEdges
        : (Plasmoid.location === PlasmaCore.Types.Floating
            ? PlasmaCore.AppletPopup.AtScreenEdges
            : PlasmaCore.AppletPopup.AtScreenEdges | PlasmaCore.AppletPopup.AtPanelEdges)
    // A submenu overlaps its parent by two pixels, as Windows lays a
    // submenu over its menu's edge: its border lies on the parent's last
    // opaque pixel and its body covers the parent's border. Side by side,
    // the two translucent borders made a see-through slit between them.
    margin: parentList ? -1
        : (Plasmoid.containmentDisplayHints & PlasmaCore.Types.ContainmentPrefersFloatingApplets)
        ? Kirigami.Units.largeSpacing : 0
    popupDirection: {
        if (parentList) {
            return Application.layoutDirection === Qt.RightToLeft ? Qt.LeftEdge : Qt.RightEdge;
        }
        switch (Plasmoid.location) {
        case PlasmaCore.Types.TopEdge:
            return Qt.BottomEdge;
        case PlasmaCore.Types.LeftEdge:
            return Qt.RightEdge;
        case PlasmaCore.Types.RightEdge:
            return Qt.LeftEdge;
        default:
            return Qt.TopEdge;
        }
    }
    // Submenus never take focus: the menu that opened them keeps it and
    // passes keys on, so it does not close for losing focus.
    hideOnWindowDeactivate: !parentList
    Component.onCompleted: {
        if (parentList) {
            flags = flags | Qt.WindowDoesNotAcceptFocus;
        }
    }

    // The row under the pointer or chosen with the keyboard.
    property int currentIndex: -1

    function close(): void {
        closeChild();
        visible = false;
    }

    function closeChild(): void {
        if (childList) {
            childList.close();
            childList.destroy();
            childList = null;
        }
    }

    function activate(index: int): void {
        const entry = layoutRows[index];
        if (!entry || entry.row.header || entry.row.enabled === false) {
            return;
        }
        if (entry.row.submenu) {
            openSubmenu(index);
            return;
        }
        const trigger = entry.row.trigger;
        if (trigger) {
            trigger();
        }
        finished();
    }

    function openSubmenu(index: int): void {
        const entry = layoutRows[index];
        if (childList && childList.openedFrom === index) {
            return;
        }
        closeChild();
        childList = submenuComponent.createObject(null, {
            parentList: jumpList,
            openedFrom: index,
            visualParent: rowRepeater.itemAt(index),
            sections: entry.row.submenu(),
        });
        childList.finished.connect(jumpList.finished);
        childList.visible = true;
    }

    function isSelectable(index: int): bool {
        const entry = layoutRows[index];
        return entry !== undefined && !entry.row.header && entry.row.enabled !== false;
    }

    function step(delta: int): void {
        let index = currentIndex;
        for (let i = 0; i < layoutRows.length; ++i) {
            index = (index + delta + layoutRows.length) % layoutRows.length;
            if (isSelectable(index)) {
                currentIndex = index;
                flick.ensureVisible(index);
                return;
            }
        }
    }

    // Keys reach the deepest open submenu first.
    function handleKey(event: KeyEvent): void {
        if (childList && childList.visible && childList.currentIndex >= 0) {
            childList.handleKey(event);
            if (event.accepted) {
                return;
            }
        }
        event.accepted = true;
        switch (event.key) {
        case Qt.Key_Up:
            step(-1);
            break;
        case Qt.Key_Down:
            step(1);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Space:
            activate(currentIndex);
            if (childList) {
                childList.step(1);
            }
            break;
        case Qt.Key_Right:
            if (layoutRows[currentIndex]?.row.submenu) {
                openSubmenu(currentIndex);
                childList.step(1);
            } else {
                event.accepted = false;
            }
            break;
        case Qt.Key_Left:
        case Qt.Key_Escape:
            if (parentList) {
                parentList.closeChild();
            } else if (event.key === Qt.Key_Escape) {
                close();
            } else {
                event.accepted = false;
            }
            break;
        default:
            event.accepted = false;
        }
    }

    // Which row of the parent this submenu belongs to.
    property int openedFrom: -1

    onVisibleChanged: {
        if (visible) {
            takeBorders();
        } else {
            closeChild();
        }
    }

    // A submenu is another of these, created from this file (a type
    // cannot instantiate itself inline).
    readonly property Component submenuComponent: Qt.createComponent(Qt.resolvedUrl("JumpListWindow.qml"))

    // The theme's frame is an item in this (transparent) window: hidden,
    // so the border shows what is behind, as on Windows 10. KWin still
    // draws the theme's shadow.
    readonly property Item themeFrame: {
        for (const child of contentItem.children) {
            if (String(child).startsWith("PlasmaQuick::DialogBackground")) {
                return child;
            }
        }
        return null;
    }
    Binding {
        target: jumpList.themeFrame
        when: target !== null
        property: "visible"
        value: false
    }

    mainItem: Item {
        implicitWidth: jumpList.windowWidth - jumpList.leftPadding - jumpList.rightPadding
        implicitHeight: jumpList.windowHeight - jumpList.topPadding - jumpList.bottomPadding
        focus: true
        Keys.onPressed: event => jumpList.handleKey(event)
    }

    // The jump list itself, over the whole window (the frame's padding
    // included): the border, then the sections.
    Item {
        parent: jumpList.contentItem
        z: 1000
        width: jumpList.windowWidth
        height: jumpList.windowHeight

        // The border, shared with the clock's flyout: "flyout" in the
        // theme's widgets/windowsmodern-surfaces.svg, 1 px on the edges
        // that have one.
        KSvg.FrameSvgItem {
            anchors.fill: parent
            imagePath: jumpList.surfacesPath
            prefix: "flyout"
            enabledBorders: (jumpList.borderTop > 0 ? KSvg.FrameSvg.TopBorder : 0)
                | (jumpList.borderBottom > 0 ? KSvg.FrameSvg.BottomBorder : 0)
                | (jumpList.borderLeft > 0 ? KSvg.FrameSvg.LeftBorder : 0)
                | (jumpList.borderRight > 0 ? KSvg.FrameSvg.RightBorder : 0)
        }

        Flickable {
            id: flick
            x: jumpList.borderLeft
            y: jumpList.borderTop
            width: jumpList.contentWidth
            height: jumpList.bodyHeight
            contentWidth: width
            contentHeight: jumpList.naturalHeight
            clip: contentHeight > height
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds

            function ensureVisible(index: int): void {
                const entry = jumpList.layoutRows[index];
                if (entry.y < contentY) {
                    contentY = entry.y;
                } else if (entry.y + entry.height > contentY + height) {
                    contentY = entry.y + entry.height - height;
                }
            }

            // Section backgrounds, padding included.
            Repeater {
                model: {
                    const blocks = [];
                    let y = 0;
                    for (const section of jumpList.sections) {
                        if (section.rows.length === 0) {
                            continue;
                        }
                        let height = 2 * jumpList.sectionPadding;
                        for (const row of section.rows) {
                            height += row.header ? jumpList.headerHeight : jumpList.rowHeight;
                        }
                        blocks.push({ y, height, style: section.style });
                        y += height;
                    }
                    return blocks;
                }
                delegate: KSvg.SvgItem {
                    required property var modelData
                    y: modelData.y
                    width: jumpList.contentWidth
                    height: modelData.height
                    imagePath: jumpList.surfacesPath
                    elementId: modelData.style === "tasks" ? "jump-list-tasks" : "jump-list"
                }
            }

            Repeater {
                id: rowRepeater
                model: jumpList.layoutRows

                delegate: Item {
                    id: rowItem
                    required property var modelData
                    required property int index
                    readonly property var row: modelData.row
                    readonly property bool tasksStyle: modelData.style === "tasks"
                    readonly property bool lit: jumpList.currentIndex === index && jumpList.isSelectable(index)
                    readonly property bool enabledRow: row.enabled !== false
                    readonly property bool pressed: rowMouse.pressed && rowMouse.containsMouse && enabledRow

                    y: modelData.y
                    width: jumpList.contentWidth
                    height: modelData.height
                    // Windows 10 presses a row down: 254 px wide to 248.
                    scale: pressed ? 0.976 : 1

                    Accessible.role: row.header ? Accessible.StaticText
                        : (row.checked !== undefined ? Accessible.CheckBox : Accessible.MenuItem)
                    Accessible.name: row.text
                    Accessible.checkable: row.checked !== undefined
                    Accessible.checked: row.checked === true
                    Accessible.onPressAction: jumpList.activate(index)

                    Rectangle {
                        visible: rowItem.lit || rowItem.pressed
                        x: 1
                        y: 1
                        width: parent.width - 2
                        height: parent.height - 2
                        color: rowItem.pressed ? jumpList.pressedColor
                             : rowItem.tasksStyle ? jumpList.tasksHoverColor : jumpList.listHoverColor
                    }

                    // A checked row shows a check mark where the icon goes.
                    Kirigami.Icon {
                        readonly property bool checkMark: rowItem.row.checked === true
                        visible: !rowItem.row.header && (checkMark || !!rowItem.row.icon)
                        x: 13
                        y: Math.round((parent.height - height) / 2)
                        width: jumpList.iconSize
                        height: jumpList.iconSize
                        source: checkMark ? "checkmark" : (rowItem.row.icon || "")
                        isMask: checkMark || rowItem.row.iconMask === true
                        color: rowItem.enabledRow ? jumpList.textColor : jumpList.disabledColor
                        opacity: rowItem.enabledRow || isMask ? 1 : 0.5
                    }

                    Text {
                        id: label
                        readonly property int inkLeft: rowItem.row.header ? 13 : jumpList.textLeft
                        x: inkLeft - Math.round(metrics.tightBoundingRect.x)
                        y: Math.round((rowItem.row.header ? jumpList.headerBaseline : jumpList.textBaseline) - baselineOffset)
                        width: (rowItem.row.submenu ? 224 : 248) - x
                        text: rowItem.row.text
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: rowItem.row.header ? jumpList.headerColor
                             : rowItem.enabledRow ? jumpList.textColor : jumpList.disabledColor
                        // Native text, smoothed and hinted as the user set it.
                        renderType: Text.NativeRendering
                        font.family: Kirigami.Theme.defaultFont.family
                        font.pixelSize: jumpList.fontSize

                        TextMetrics {
                            id: metrics
                            font: label.font
                            text: label.text
                        }
                    }

                    // Opens a submenu: where Windows 10 puts a row's pin.
                    Kirigami.Icon {
                        visible: !!rowItem.row.submenu
                        x: 232
                        y: Math.round((parent.height - height) / 2)
                        width: 16
                        height: 16
                        source: Application.layoutDirection === Qt.RightToLeft ? "go-previous" : "go-next"
                        isMask: true
                        color: rowItem.enabledRow ? jumpList.textColor : jumpList.disabledColor
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        enabled: !rowItem.row.header
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onEntered: {
                            jumpList.currentIndex = rowItem.index;
                            if (rowItem.row.submenu && rowItem.enabledRow) {
                                submenuTimer.restart();
                            } else {
                                submenuTimer.stop();
                                jumpList.closeChild();
                            }
                        }
                        onExited: {
                            if (jumpList.currentIndex === rowItem.index && !jumpList.childList) {
                                jumpList.currentIndex = -1;
                            }
                        }
                        onClicked: jumpList.activate(rowItem.index)
                    }
                }
            }
        }
    }

    // Hovering a submenu row opens it after a moment, as menus do.
    Timer {
        id: submenuTimer
        interval: Kirigami.Units.longDuration
        onTriggered: {
            if (jumpList.layoutRows[jumpList.currentIndex]?.row.submenu) {
                jumpList.openSubmenu(jumpList.currentIndex);
            }
        }
    }
}
