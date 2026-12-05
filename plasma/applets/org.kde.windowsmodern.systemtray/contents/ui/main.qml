/*
    SPDX-FileCopyrightText: 2011 Marco Martin <mart@kde.org>
    SPDX-FileCopyrightText: 2020 Konrad Materka <materka@gmail.com>
    SPDX-FileCopyrightText: 2026 Nathaniel Krebs <areyoufeelingitnowmrkrebs@gmail.com>

    SPDX-License-Identifier: LGPL-2.0-or-later
*/
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Window

import org.kde.draganddrop as DnD
import org.kde.kirigami as Kirigami
import org.kde.kitemmodels as KItemModels
import org.kde.ksvg as KSvg
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

ContainmentItem {
    id: root

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property bool reverseLayout: Plasmoid.configuration.reverseIconOrder

    Layout.minimumWidth: vertical ? Kirigami.Units.iconSizes.small : mainLayout.implicitWidth
    Layout.minimumHeight: vertical ? mainLayout.implicitHeight : Kirigami.Units.iconSizes.small

    LayoutMirroring.enabled: !vertical && ((Application.layoutDirection === Qt.RightToLeft) !== reverseLayout)
    LayoutMirroring.childrenInherit: true

    readonly property alias systemTrayState: systemTrayState
    readonly property alias itemSize: tasksGrid.itemSize
    readonly property alias visibleLayout: tasksGrid
    readonly property alias hiddenLayout: overflowWindow.layout
    readonly property bool oneRowOrColumn: tasksGrid.rowsOrColumns === 1

    readonly property alias hiddenModel: hiddenModel

    // Windows 10's tray, measured at 100% on the 40 px taskbar: 22 px
    // buttons, 2 px apart; the chevron's button is 24 px, 1 px from the
    // first icon. Windows' glyphs fill 16 px; the icon theme's are 22 px
    // drawings with a margin, so they are shown at 22 px (their own size:
    // sharp, and about 16 px of ink), not shrunk to 16.
    readonly property int buttonGap: 2
    readonly property int hiddenIconSize: Kirigami.Units.iconSizes.smallMedium

    readonly property bool isDark: {
        const bg = Kirigami.Theme.backgroundColor;
        return (bg.r * 0.299 + bg.g * 0.587 + bg.b * 0.114) < 0.5;
    }
    // A lit button: the clock's colour (#272727 on #101010 dark, #F5F5F5
    // on #EEEEEE light).
    readonly property color litColor: isDark ? Qt.rgba(1, 1, 1, 0.098) : Qt.rgba(1, 1, 1, 0.41)
    // A hovered cell in the chevron's flyout: white over the flyout's grey
    // (the theme's "hidden-icons", #282828 / #E4E4E4 opaque), the share
    // that gives Windows 10's #3D3D3D / #EFEFEF over the opaque grey, and
    // lightens a translucent one alike.
    readonly property color overflowHoverColor: isDark ? Qt.rgba(1, 1, 1, 0.098) : Qt.rgba(1, 1, 1, 0.41)

    // The panel insets applets from its edges; Windows lights a button
    // over the taskbar's whole thickness.
    readonly property var containerMargins: {
        for (let item = root.parent; item; item = item.parent) {
            if (item.isAppletContainer) {
                return item.getMargins;
            }
        }
        return undefined;
    }
    readonly property real barInsetTop: containerMargins ? containerMargins("top", true) : 0
    readonly property real barInsetBottom: containerMargins ? containerMargins("bottom", true) : 0
    readonly property real barInsetLeft: containerMargins ? containerMargins("left", true) : 0
    readonly property real barInsetRight: containerMargins ? containerMargins("right", true) : 0

    Component.onCompleted: {
        // We need all the plasmoiditems to be there for correct working of shortcuts.
        // Instantiators create the plasmoiditems: ensure this is done after
        // this containmentitem actually  exists so they can be immediately parented properly
        // set active and not the model, as this will cause an assert deep in Qt
        activeInstantiator.active = true;
        hiddenInstantiator.active = true;
    }

    Connections {
        target: Plasmoid
        function onActivated() {
            systemTrayState.expanded = !systemTrayState.expanded;
        }
    }

    KItemModels.KSortFilterProxyModel {
        id: activeModel
        filterRoleName: "effectiveStatus"
        filterRowCallback: (sourceRow, sourceParent) => {
            let value = sourceModel.data(sourceModel.index(sourceRow, 0, sourceParent), filterRole);
            return value === PlasmaCore.Types.ActiveStatus;
        }
        Component.onCompleted: sourceModel = Plasmoid.systemTrayModel // avoid unnecessary binding, it causes loops
    }

    KItemModels.KSortFilterProxyModel {
        id: hiddenModel
        filterRoleName: "effectiveStatus"
        filterRowCallback: (sourceRow, sourceParent) => {
            let value = sourceModel.data(sourceModel.index(sourceRow, 0, sourceParent), filterRole);
            return value === PlasmaCore.Types.PassiveStatus
        }
        Component.onCompleted: sourceModel = Plasmoid.systemTrayModel // avoid unnecessary binding, it causes loops
    }

    Instantiator {
        id: hiddenInstantiator
        // It's important that those are inactive at creation time
        // to not create plasmoiditems too soon
        active: false
        model: hiddenModel
        delegate: Connections {
            required property QtObject applet
            required property int row
            target: applet
            function onExpandedChanged(expanded: bool) {
                if (expanded) {
                    systemTrayState.setActiveApplet(applet, row)
                }
            }
        }
    }

    Instantiator {
        id: activeInstantiator
        active: false
        model:activeModel
        delegate: Connections {
            required property QtObject applet
            required property int row
            target: applet
            function onExpandedChanged(expanded: bool) {
                if (expanded) {
                    systemTrayState.setActiveApplet(applet, row)
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent

        onWheel: wheel => {
            // Don't propagate unhandled wheel events
            wheel.accepted = true;
        }

        SystemTrayState {
            id: systemTrayState
        }

        DnD.DropArea {
            anchors.fill: parent

            preventStealing: true

            /** Extracts the name of the system tray applet in the drag data if present
            * otherwise returns null*/
            function systemTrayAppletName(event) {
                if (event.mimeData.formats.indexOf("text/x-plasmoidservicename") < 0) {
                    return null;
                }
                const plasmoidId = event.mimeData.getDataAsByteArray("text/x-plasmoidservicename");

                if (!Plasmoid.isSystemTrayApplet(plasmoidId)) {
                    return null;
                }
                return plasmoidId;
            }

            onDragEnter: event => {
                if (!systemTrayAppletName(event)) {
                    event.ignore();
                }
            }

            onDrop: event => {
                const plasmoidId = systemTrayAppletName(event);
                if (!plasmoidId) {
                    event.ignore();
                    return;
                }

                if (Plasmoid.configuration.extraItems.indexOf(plasmoidId) < 0) {
                    const extraItems = Plasmoid.configuration.extraItems;
                    extraItems.push(plasmoidId);
                    Plasmoid.configuration.extraItems = extraItems;
                }
            }
        }


        //Main Layout
        GridLayout {
            id: mainLayout

            rowSpacing: 0
            columnSpacing: 0
            anchors.fill: parent

            flow: root.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight

            GridView {
                id: tasksGrid

                // Explicitly define grid coordinates to prevent overlapping.
                // On a horizontal taskbar the expander ("^") is left of the
                // icons, as on Windows 10; "reverse" mirrors the whole tray.
                Layout.row: root.vertical && root.reverseLayout ? 1 : 0
                Layout.column: root.vertical ? 0 : 1

                Layout.alignment: Qt.AlignCenter

                interactive: false //disable features we don't need
                flow: root.vertical ? GridView.LeftToRight : GridView.TopToBottom

                // Tell the grid to populate bottom-to-top when flipped on a vertical panel
                verticalLayoutDirection: (root.vertical && root.reverseLayout) ? GridView.BottomToTop : GridView.TopToBottom

                // The icon size to display when not using the auto-scaling
                // setting: 22 px (see buttonGap above).
                readonly property int smallIconSize: Kirigami.Units.iconSizes.smallMedium

                readonly property bool autoSize: Plasmoid.configuration.scaleIconsToFit

                readonly property int gridThickness: root.vertical ? root.width : root.height
                // Should change to 2 rows/columns on a 56px panel (in standard DPI)
                // A horizontal taskbar holds a row per 40 px, as Windows
                // 10's: counted from our own height, which the panel's
                // insets (a few px) leave a little short of the taskbar's.
                // Not from the insets: they follow our width (a loop).
                readonly property int rowsOrColumns: autoSize ? 1
                    : !root.vertical ? Math.max(1, Math.min(count, Math.floor(gridThickness / 36)))
                    : Math.max(1, Math.min(count, Math.floor(gridThickness / (smallIconSize + Kirigami.Units.smallSpacing))))

                // Add margins only if the panel is larger than a small icon (to avoid large gaps between tiny icons)
                // On a horizontal taskbar the default spacing makes Windows
                // 10's 24 px per icon (a 22 px button and its 2 px gap).
                readonly property int cellSpacing: root.vertical
                    ? Kirigami.Units.smallSpacing * Plasmoid.configuration.iconSpacing
                    : Plasmoid.configuration.iconSpacing
                readonly property int smallSizeCellLength: gridThickness < smallIconSize ? smallIconSize : smallIconSize + cellSpacing

                cellHeight: {
                    if (root.vertical) {
                        return autoSize ? itemSize + (gridThickness < itemSize ? 0 : cellSpacing) : smallSizeCellLength
                    } else {
                        return autoSize ? root.height : Math.floor(root.height / rowsOrColumns)
                    }
                }
                cellWidth: {
                    if (root.vertical) {
                        return autoSize ? root.width : Math.floor(root.width / rowsOrColumns)
                    } else {
                        return autoSize ? itemSize + (gridThickness < itemSize ? 0 : cellSpacing) : smallSizeCellLength
                    }
                }

                //depending on the form factor, we are calculating only one dimension, second is always the same as root/parent
                implicitHeight: root.vertical ? cellHeight * Math.ceil(count / rowsOrColumns) : root.height
                implicitWidth: !root.vertical ? cellWidth * Math.ceil(count / rowsOrColumns) : root.width

                readonly property int itemSize: {
                    if (autoSize) {
                        return Kirigami.Units.iconSizes.roundedIconSize(Math.min(Math.min(root.width, root.height) / rowsOrColumns, Kirigami.Units.iconSizes.enormous))
                    } else {
                        return smallIconSize
                    }
                }

                model: activeModel

                delegate: ItemLoader {
                    id: delegate

                    width: tasksGrid.cellWidth
                    height: tasksGrid.cellHeight

                    // We need to recalculate the stacking order of the z values due to how keyboard navigation works
                    // the tab order depends exclusively from this, so we redo it as the position in the list
                    // ensuring tab navigation focuses the expected items
                    Component.onCompleted: {
                        let item = tasksGrid.itemAtIndex(index - 1);
                        if (item) {
                            Plasmoid.stackItemBefore(delegate, item)
                        } else {
                            item = tasksGrid.itemAtIndex(index + 1);
                        }
                        if (item) {
                            Plasmoid.stackItemAfter(delegate, item)
                        }
                    }
                }
            }

            ExpanderArrow {
                id: expander

                Layout.row: root.vertical && !root.reverseLayout ? 1 : 0
                Layout.column: 0

                Layout.fillWidth: vertical
                Layout.fillHeight: !vertical
                Layout.alignment: vertical ? Qt.AlignVCenter : Qt.AlignHCenter
                visible: root.hiddenLayout.itemCount > 0
            }
        }

        Timer {
            id: expandedSync
            interval: 100
            onTriggered: systemTrayState.expanded = dialog.visible || overflowWindow.visible;
        }

        // Going between the grid and an applet's page (a hidden icon
        // clicked, a page's back arrow): the window being left stays open
        // until the other has taken the focus. Closing it first hands the
        // focus elsewhere, and the other closes for losing it. (A hidden
        // window still reports its old "active": only a change counts.)
        QtObject {
            id: handOver
            property bool fromGrid: false
            property bool fromPage: false
            readonly property Connections stateConnections: Connections {
                target: systemTrayState
                function onActiveAppletChanged() {
                    if (systemTrayState.activeApplet !== null && overflowWindow.visible) {
                        handOver.fromGrid = true;
                        handOverTimeout.restart();
                    } else if (systemTrayState.activeApplet === null && dialog.visible && systemTrayState.expanded) {
                        handOver.fromPage = true;
                        handOverTimeout.restart();
                    }
                }
            }
            readonly property Connections dialogConnections: Connections {
                target: dialog
                function onActiveChanged() {
                    if (dialog.active) {
                        handOver.fromGrid = false;
                    }
                }
            }
            readonly property Connections gridConnections: Connections {
                target: overflowWindow
                function onActiveChanged() {
                    if (overflowWindow.active) {
                        handOver.fromPage = false;
                    }
                }
            }
            readonly property Timer timeout: Timer {
                id: handOverTimeout
                interval: 500
                onTriggered: handOver.fromGrid = handOver.fromPage = false
            }
        }

        // Windows 10 closes the tray's flyouts on any click outside them.
        // Plasma closes them only when another window takes focus, and the
        // panel never does: while one is open, presses on the panel
        // outside the tray close it, and go on to whatever is under them.
        // Presses on the tray are its own (the chevron toggles, an icon
        // switches pages).
        MouseArea {
            parent: root.Window.window ? root.Window.window.contentItem : root
            anchors.fill: parent
            z: 1000000
            enabled: overflowWindow.visible || dialog.visible
            visible: enabled
            acceptedButtons: Qt.AllButtons
            onPressed: mouse => {
                if (!root.contains(mapToItem(root, mouse.x, mouse.y))) {
                    systemTrayState.expanded = false;
                }
                mouse.accepted = false;
            }
        }

        // The chevron's flyout: Windows 10's grid of hidden icons.
        OverflowWindow {
            id: overflowWindow
            visualParent: expander
            margin: dialog.margin
            visible: systemTrayState.expanded && (systemTrayState.activeApplet === null || handOver.fromGrid)
            onVisibleChanged: {
                if (!visible) {
                    expandedSync.restart();
                }
            }
        }

        //Main popup
        PlasmaCore.AppletPopup {
            id: dialog
            objectName: "popupWindow"
            visualParent: root
            popupDirection: switch (Plasmoid.location) {
                case PlasmaCore.Types.TopEdge:
                    return Qt.BottomEdge
                case PlasmaCore.Types.LeftEdge:
                    return Qt.RightEdge
                case PlasmaCore.Types.RightEdge:
                    return Qt.LeftEdge
                default:
                    return Qt.TopEdge
            }
            margin: (Plasmoid.containmentDisplayHints & PlasmaCore.Types.ContainmentPrefersFloatingApplets) ? Kirigami.Units.largeSpacing : 0

            Behavior on margin {
                NumberAnimation {
                    // Since the panel animation won't be perfectly in sync,
                    // using a duration larger than the panel animation results
                    // in a better-looking animation.
                    duration: Kirigami.Units.veryLongDuration
                    easing.type: Easing.OutCubic
                }
            }

            floating: Plasmoid.location == PlasmaCore.Desktop

            removeBorderStrategy: Plasmoid.location === PlasmaCore.Types.Floating
                ? PlasmaCore.AppletPopup.AtScreenEdges
                : PlasmaCore.AppletPopup.AtScreenEdges | PlasmaCore.AppletPopup.AtPanelEdges


            hideOnWindowDeactivate: !Plasmoid.configuration.pin
            // The chevron's grid has its own window (OverflowWindow.qml).
            visible: systemTrayState.expanded && (systemTrayState.activeApplet !== null || handOver.fromPage)
            appletInterface: root

            // Windows 10's network and volume flyouts are the clock
            // flyout's surface, not the theme's popup frame (a lighter,
            // more see-through centre than our flyouts, with Windows 11's
            // rounded mask). The theme's solid frame is kept for its
            // margins and its square mask (the region KWin blurs), hidden;
            // "tray-flyout" from the theme's surfaces fills the window
            // instead, opaque or translucent with the panel, as every popup
            // of a panel applet does.
            backgroundHints: PlasmaCore.AppletPopup.SolidBackground
            readonly property bool panelOpaque: Plasmoid.containmentDisplayHints & PlasmaCore.Types.ContainmentPrefersOpaqueBackground
            readonly property string surfacesPath: panelOpaque ? "solid/widgets/windowsmodern-surfaces" : "widgets/windowsmodern-surfaces"
            readonly property Item themeFrame: {
                for (const child of dialog.contentItem.children) {
                    if (String(child).startsWith("PlasmaQuick::DialogBackground")) {
                        return child;
                    }
                }
                return null;
            }
            Binding {
                target: dialog.themeFrame
                when: target !== null
                property: "visible"
                value: false
            }
            KSvg.SvgItem {
                parent: dialog.contentItem
                z: -1
                anchors.fill: parent
                imagePath: dialog.surfacesPath
                elementId: "tray-flyout"
            }
            // The 1 px border (the clock's and jump list's), on the edges
            // the frame keeps (none against the panel or the screen).
            KSvg.FrameSvgItem {
                parent: dialog.contentItem
                z: 998
                anchors.fill: parent
                imagePath: dialog.surfacesPath
                prefix: "flyout"
                enabledBorders: ((dialog.borders & Qt.TopEdge) ? KSvg.FrameSvg.TopBorder : 0)
                    | ((dialog.borders & Qt.BottomEdge) ? KSvg.FrameSvg.BottomBorder : 0)
                    | ((dialog.borders & Qt.LeftEdge) ? KSvg.FrameSvg.LeftBorder : 0)
                    | ((dialog.borders & Qt.RightEdge) ? KSvg.FrameSvg.RightBorder : 0)
            }

            onVisibleChanged: {
                if (!visible) {
                    expandedSync.restart();
                } else {
                    dialog.requestActivate();
                    if (expandedRepresentation.plasmoidContainer.visible) {
                        expandedRepresentation.plasmoidContainer.forceActiveFocus();
                    }
                }
            }
            mainItem: ExpandedRepresentation {
                id: expandedRepresentation

                Keys.onEscapePressed: event => {
                    systemTrayState.expanded = false
                }

                // Being there forces the items to fully load, and they will be reparented in the stack one by one, this item is *never* visible
                // it's important this item is parented to the popup, otherwise the full representation will be reparented every time the popup opens or closes
                Item {
                    id: preloadedStorage
                    visible: false
                }

                // Draws a line between the applet dialog and the panel
                KSvg.SvgItem {
                    id: separator
                    // Only draw for popups of panel applets, not desktop applets
                    visible: [PlasmaCore.Types.TopEdge, PlasmaCore.Types.LeftEdge, PlasmaCore.Types.RightEdge, PlasmaCore.Types.BottomEdge]
                        .includes(Plasmoid.location) && !dialog.margin
                    anchors {
                        topMargin: -dialog.topPadding
                        leftMargin: -dialog.leftPadding
                        rightMargin: -dialog.rightPadding
                        bottomMargin: -dialog.bottomPadding
                    }
                    z: 999 /* Draw the line on top of the applet */
                    elementId: (Plasmoid.location === PlasmaCore.Types.TopEdge || Plasmoid.location === PlasmaCore.Types.BottomEdge) ? "horizontal-line" : "vertical-line"
                    imagePath: "widgets/line"
                    // QTBUG-120464: Use AnchorChanges instead of bindings as it's officially supported: https://doc.qt.io/qt-6/qtquick-positioning-anchors.html#changing-anchors
                    states: [
                        State {
                            when: Plasmoid.location === PlasmaCore.Types.TopEdge
                            AnchorChanges {
                                target: separator
                                anchors {
                                    top: separator.parent.top
                                    left: separator.parent.left
                                    right: separator.parent.right
                                }
                            }
                            PropertyChanges {
                                separator.height: 1
                            }
                        },
                        State {
                            when: Plasmoid.location === PlasmaCore.Types.LeftEdge
                            AnchorChanges {
                                target: separator
                                anchors {
                                    left: separator.parent.left
                                    top: separator.parent.top
                                    bottom: separator.parent.bottom
                                }
                            }
                            PropertyChanges {
                                separator.width: 1
                            }
                        },
                        State {
                            when: Plasmoid.location === PlasmaCore.Types.RightEdge
                            AnchorChanges {
                                target: separator
                                anchors {
                                    top: separator.parent.top
                                    right: separator.parent.right
                                    bottom: separator.parent.bottom
                                }
                            }
                            PropertyChanges {
                                separator.width: 1
                            }
                        },
                        State {
                            when: Plasmoid.location === PlasmaCore.Types.BottomEdge
                            AnchorChanges {
                                target: separator
                                anchors {
                                    left: separator.parent.left
                                    right: separator.parent.right
                                    bottom: separator.parent.bottom
                                }
                            }
                            PropertyChanges {
                                separator.height: 1
                            }
                        }
                    ]
                }

                LayoutMirroring.enabled: Application.layoutDirection === Qt.RightToLeft
                LayoutMirroring.childrenInherit: true
            }
        }
    }
}
