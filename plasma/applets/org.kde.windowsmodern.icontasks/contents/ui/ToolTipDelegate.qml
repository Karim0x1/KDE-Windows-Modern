/*
    SPDX-FileCopyrightText: 2013 Sebastian Kügler <sebas@kde.org>
    SPDX-FileCopyrightText: 2014 Martin Gräßlin <mgraesslin@kde.org>
    SPDX-FileCopyrightText: 2016 Kai Uwe Broulik <kde@privat.broulik.de>
    SPDX-FileCopyrightText: 2017 Roman Gilg <subdiff@gmail.com>
    SPDX-FileCopyrightText: 2024 Nate Graham <nate@kde.org>

    SPDX-License-Identifier: LGPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQml.Models
import QtQuick

import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.private.mpris as Mpris
import org.kde.kirigami as Kirigami
import org.kde.ksvg as KSvg

import org.kde.plasma.plasmoid

Loader {
    id: toolTipDelegate

    // Above the thumbnail cards' hover highlight, which sits in the popup's
    // contentItem next to this item (see ToolTipInstance.qml).
    z: 1

    property Task parentTask
    property /*QModelIndex*/var rootIndex

    property string appName
    property int pidParent
    property bool isGroup

    property /*list<WId> where WId = int|string*/ var windows: []
    readonly property bool isWin: windows.length > 0

    property /*QIcon*/ var icon
    property url launcherUrl
    property bool isLauncher
    property bool isMinimized

    // Needed for generateSubtext()
    property string display
    property string genericName
    property /*list<var>*/ var virtualDesktops: [] // Can't use list<var> because of QTBUG-127600
    property bool isOnAllVirtualDesktops
    property list<string> activities: []

    property bool smartLauncherCountVisible
    property int smartLauncherCount

    property bool blockingUpdates: false
    property rect windowGeometry: Qt.rect(0, 0, 0, 0)

    readonly property bool isVerticalPanel: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    // Thumbnail cards: one height, the window's width up to 16:9, and the
    // same padding on every side of the hover highlight. Windows 10 at
    // 100%: previews up to 192 x 108 px.
    readonly property int thumbnailHeight: 108
    readonly property int thumbnailMaximumWidth: 192
    readonly property int thumbnailMinimumWidth: Kirigami.Units.gridUnit * 6   // room for a short title
    // Padding around a card's content inside its hover highlight, the same
    // on all four sides: 8 px, as on Windows 10 at 100% scale.
    readonly property int cardPadding: Kirigami.Units.smallSpacing * 2
    // The band at a card's top holding the title and the close button.
    readonly property int headerBand: 32
    // Widest card; also the width of text-only tooltips (no thumbnails)
    readonly property int tooltipInstanceMaximumWidth: Plasmoid.configuration.showToolTips
        ? thumbnailMaximumWidth + 2 * cardPadding
        : Kirigami.Units.gridUnit * 13
    // Windows 10: 1 px of unlit popup between two cards' highlights.
    readonly property int tileSpacing: 1

    // These properties are required to make tooltip interactive when there is a player but no window is present.
    readonly property Mpris.PlayerContainer playerData: mpris2Source.playerForLauncherUrl(launcherUrl, pidParent)

    LayoutMirroring.enabled: Application.layoutDirection === Qt.RightToLeft
    LayoutMirroring.childrenInherit: true

    active: !blockingUpdates && rootIndex !== undefined && ((parentTask && parentTask.containsMouse) || Window.visibility !== Window.Hidden)
    asynchronous: true

    sourceComponent: isGroup ? groupToolTip : singleTooltip

    // Windows 10's preview popup is its own grey, not the tooltip's, so the
    // cards' white highlights show in both modes, and it has no border:
    // this fills the whole popup, frame included, below the cards'
    // highlights (ToolTipInstance.qml), in the popup's contentItem. The
    // grey comes from the Plasma theme ("preview-popup" in
    // widgets/windowsmodern-surfaces.svg) and follows the panel's opacity,
    // as every popup of a panel applet does: opaque (solid/) while the
    // panel is, else Windows 10's translucent grey while KWin's Blur effect
    // is on (Plasma then loads the theme's translucent/ file and blurs
    // behind the popup).
    readonly property bool lightTheme: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Light
    readonly property bool thumbnails: isWin && Plasmoid.configuration.showToolTips
    // The preview popup's window, or null. Both delegates are declared in
    // main.qml, inside the panel: until the popup takes this item (and after
    // it gives it back), Window.window is the panel's window, and anything
    // put in its contentItem covers the whole taskbar.
    readonly property var popupWindow: Window.window && Window.window !== tasks.Window.window ? Window.window : null
    // The tooltip window's theme frame (widgets/tooltip, opaque #2C2C2C,
    // in translucent/ too) lay under the grey below, so the preview could
    // never be see-through: #323232 at 80% over it is an opaque #313131.
    // Hidden while the grey is shown; plain tooltips (a pinned app without
    // windows) share the window and keep it.
    readonly property Item themeFrame: {
        const content = popupWindow?.contentItem;
        if (!content) {
            return null;
        }
        for (const child of content.children) {
            if (String(child).startsWith("PlasmaQuick::DialogBackground")) {
                return child;
            }
        }
        return null;
    }
    Binding {
        target: toolTipDelegate.themeFrame
        when: target !== null && previewGrey.visible
        property: "visible"
        value: false
        restoreMode: Binding.RestoreBindingOrValue
    }

    KSvg.SvgItem {
        id: previewGrey
        parent: toolTipDelegate.popupWindow?.contentItem ?? toolTipDelegate
        z: 0.25
        visible: toolTipDelegate.popupWindow !== null && toolTipDelegate.thumbnails && toolTipDelegate.status === Loader.Ready
        // (parent is null for a moment while the popup is torn down)
        width: parent?.width ?? 0
        height: parent?.height ?? 0
        imagePath: (Plasmoid.containmentDisplayHints & PlasmaCore.Types.ContainmentPrefersOpaqueBackground)
            ? "solid/widgets/windowsmodern-surfaces" : "widgets/windowsmodern-surfaces"
        elementId: "preview-popup"
    }

    Component {
        id: singleTooltip

        ToolTipInstance {
            index: 0 // TODO: maybe set to -1, because that's what the component checks against?
            submodelIndex: toolTipDelegate.rootIndex
            appPid: toolTipDelegate.pidParent
            display: toolTipDelegate.display
            isMinimized: toolTipDelegate.isMinimized
            isOnAllVirtualDesktops: toolTipDelegate.isOnAllVirtualDesktops
            virtualDesktops: toolTipDelegate.virtualDesktops
            activities: toolTipDelegate.activities
            windowGeometry: toolTipDelegate.windowGeometry
            model: null
        }
    }

    Component {
        id: groupToolTip

        // Windows Modern: a plain ListView, not PlasmaComponents3.ScrollView.
        // The ScrollView clips to its bounds, cutting off the top of the close
        // button (which reaches into the popup's frame to sit in the card's
        // corner), and shows its scroll bars from its geometry: while the
        // popup resizes to the cards (a thumbnail's shape is known once its
        // picture plays), a scroll bar appeared and reserved a dead strip
        // below the cards (and a binding loop on bottomPadding). Here the list
        // clips, scrolls and shows a scroll bar only when the windows do not
        // fit on the screen, decided from the content alone.
        Item {
            id: groupToolTipRoot

            readonly property bool horizontal: groupToolTipListView.orientation === ListView.Horizontal
            // 2 * Kirigami.Units.smallSpacing is for the margin of tooltipDialog
            readonly property real maximumWidth: Screen.desktopAvailableWidth - 2 * Kirigami.Units.smallSpacing
            readonly property real maximumHeight: Screen.desktopAvailableHeight - 2 * Kirigami.Units.smallSpacing
            readonly property bool overflows: horizontal
                ? groupToolTipListView.contentWidth > maximumWidth
                : groupToolTipListView.contentHeight > maximumHeight
            readonly property real scrollBarSpace: !overflows ? 0
                : horizontal ? horizontalBar.implicitHeight : verticalBar.implicitWidth

            implicitWidth: {
                // when vertical, all delegates have the same fixed width, but with an extra
                // gridUnit when thumbnails are disabled to match the default tooltip margins
                if (!horizontal) {
                    return toolTipDelegate.tooltipInstanceMaximumWidth
                        + (toolTipDelegate.thumbnails ? 0 : Kirigami.Units.gridUnit) + scrollBarSpace
                }
                // Thumbnail cards follow their window's shape, so the estimate
                // (every card at its widest) is only a stand-in until the
                // cards exist; a floor would leave empty space at the end.
                const width = groupToolTipListView.contentWidth > 0
                    ? groupToolTipListView.contentWidth : delegateModel.estimatedWidth
                return Math.min(maximumWidth, width)
            }

            implicitHeight: {
                // currentItem is never unloaded, so we use it for sizing. Default to the same value
                // that estimatedHeight while it's not available
                const listContentHeight = horizontal
                    ? groupToolTipListView.currentItem?.implicitHeight ?? toolTipDelegate.tooltipInstanceMaximumWidth
                    : groupToolTipListView.contentHeight
                return Math.min(maximumHeight, Math.max(delegateModel.estimatedHeight, listContentHeight))
                    + (horizontal ? scrollBarSpace : 0)
            }

            Kirigami.WheelHandler {
                target: groupToolTipListView
                // `Qt.styleHints.wheelScrollLines * 20` is the default scroll speed.
                horizontalStepSize: Application.styleHints.wheelScrollLines * 20
                verticalStepSize: Application.styleHints.wheelScrollLines * 20
            }

            ListView {
                id: groupToolTipListView

                anchors {
                    fill: parent
                    bottomMargin: groupToolTipRoot.horizontal ? groupToolTipRoot.scrollBarSpace : 0
                    rightMargin: groupToolTipRoot.horizontal ? 0 : groupToolTipRoot.scrollBarSpace
                }
                clip: groupToolTipRoot.overflows
                // Never dragged (wheel and scroll bar scroll it): a flickable
                // would take the presses meant for the cards' click areas,
                // which lie below the cards (ToolTipInstance.qml).
                interactive: false
                boundsBehavior: Flickable.StopAtBounds

                PlasmaComponents3.ScrollBar.horizontal: PlasmaComponents3.ScrollBar {
                    id: horizontalBar
                    parent: groupToolTipRoot
                    x: 0
                    y: groupToolTipRoot.height - height
                    width: groupToolTipRoot.width
                    policy: groupToolTipRoot.horizontal && groupToolTipRoot.overflows
                        ? PlasmaComponents3.ScrollBar.AlwaysOn : PlasmaComponents3.ScrollBar.AlwaysOff
                }
                PlasmaComponents3.ScrollBar.vertical: PlasmaComponents3.ScrollBar {
                    id: verticalBar
                    parent: groupToolTipRoot
                    x: groupToolTipRoot.width - width
                    y: 0
                    height: groupToolTipRoot.height
                    policy: !groupToolTipRoot.horizontal && groupToolTipRoot.overflows
                        ? PlasmaComponents3.ScrollBar.AlwaysOn : PlasmaComponents3.ScrollBar.AlwaysOff
                }

                model: delegateModel

                orientation: toolTipDelegate.isVerticalPanel || !Plasmoid.configuration.showToolTips ? ListView.Vertical : ListView.Horizontal
                reuseItems: true

                spacing: Plasmoid.configuration.showToolTips ? toolTipDelegate.tileSpacing : 0

                // Required to know whether to display the media player buttons on the first window or not
                property bool hasTrackInATitle: {
                    // An empty track (Chromium's idle player) matches every title.
                    const track = toolTipDelegate.playerData?.track ?? ""
                    if (track.length === 0) {
                        return false
                    }
                    var found = false
                    for (var i=0; i<model.items.count && !found; i++) {
                        found = model.items.get(i).model.display.includes(track)
                    }
                    return found
                }

                Component.onCompleted: if (parentTask.model.IsActive && groupToolTipRoot.overflows) {
                    groupToolTipListView.positionViewAtIndex(tasksModel.activeTask.row, ListView.Center)
                }
                // Cards that all fit never stay scrolled (the popup grows to
                // them after a first, narrower layout).
                onWidthChanged: if (!groupToolTipRoot.overflows) positionViewAtBeginning()
                onHeightChanged: if (!groupToolTipRoot.overflows) positionViewAtBeginning()
            }

            DelegateModel {
                id: delegateModel

                // On Wayland, a tooltip has a significant resizing process, so estimate the size first.
                readonly property real estimatedWidth: (toolTipDelegate.isVerticalPanel || !Plasmoid.configuration.showToolTips ? 1 : count) * (toolTipDelegate.tooltipInstanceMaximumWidth + toolTipDelegate.tileSpacing) - toolTipDelegate.tileSpacing
                readonly property real estimatedHeight: (toolTipDelegate.isVerticalPanel || !Plasmoid.configuration.showToolTips ? count : 1) * (Plasmoid.configuration.showToolTips ? (toolTipDelegate.tooltipInstanceMaximumWidth / 2 + toolTipDelegate.tileSpacing) : Kirigami.Units.gridUnit * 2) - toolTipDelegate.tileSpacing

                model: tasksModel

                rootIndex: toolTipDelegate.rootIndex
                onRootIndexChanged: {
                    if (parentTask.model.IsActive && groupToolTipRoot.overflows) {
                            groupToolTipListView.positionViewAtIndex(tasksModel.activeTask.row, ListView.Center)
                    } else {
                        groupToolTipListView.positionViewAtBeginning() // Fix a visual glitch (when the mouse moves from a tooltip with a moved scrollbar to another tooltip without a scrollbar)
                    }
                }

                delegate: ToolTipInstance {
                    submodelIndex: tasksModel.makeModelIndex(toolTipDelegate.rootIndex.row, index)
                    appPid: model.AppPid
                    // 'display' is required already
                    isMinimized: model.IsMinimized
                    isOnAllVirtualDesktops: model.IsOnAllVirtualDesktops
                    virtualDesktops: model.VirtualDesktops
                    activities: model.Activities
                    hasTrackInATitle: groupToolTipListView.hasTrackInATitle
                    orientation: groupToolTipListView.orientation
                    windowGeometry: model.Geometry
                }
            }
        }
    }
}
