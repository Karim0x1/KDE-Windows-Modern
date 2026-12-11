/*
    SPDX-FileCopyrightText: 2013 Sebastian Kügler <sebas@kde.org>
    SPDX-FileCopyrightText: 2014 Martin Gräßlin <mgraesslin@kde.org>
    SPDX-FileCopyrightText: 2016 Kai Uwe Broulik <kde@privat.broulik.de>
    SPDX-FileCopyrightText: 2017 Roman Gilg <subdiff@gmail.com>
    SPDX-FileCopyrightText: 2020-2024 Nate Graham <nate@kde.org>

    SPDX-License-Identifier: LGPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects as GE

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.kwindowsystem
import org.kde.plasma.private.mpris as Mpris

Item {
    id: root

    required property var model
    required property int index
    required property /*QModelIndex*/ var submodelIndex
    required property int appPid
    required property string display
    required property bool isMinimized
    required property bool isOnAllVirtualDesktops
    required property /*list<var>*/ var virtualDesktops
    required property list<string> activities
    required property rect windowGeometry

    property bool hasTrackInATitle: false
    property int orientation: ListView.Vertical

    readonly property bool thumbnailMode: toolTipDelegate.isWin && Plasmoid.configuration.showToolTips
    readonly property bool isActiveWindow: toolTipDelegate.isWin && (toolTipDelegate.parentTask?.model.IsActive ?? false)
        && (!toolTipDelegate.isGroup || root.index === tasksModel.activeTask.row)

    // Thumbnail mode: every preview has the same height and
    // the window's own shape, so a card is as wide as its thumbnail (up to
    // 16:9), and its content has the same padding on all four sides of the
    // hover highlight.
    readonly property int cardPadding: root.thumbnailMode ? toolTipDelegate.cardPadding : 0
    // Sides that touch the popup's edge: all four for a single card; in a
    // group, the first and last card's outer ends and every card's long sides.
    readonly property var groupView: root.ListView.view
    readonly property bool groupVertical: groupView ? groupView.orientation === ListView.Vertical : false
    readonly property bool groupMirrored: groupView ? groupView.effectiveLayoutDirection === Qt.RightToLeft : false
    readonly property bool isFirst: !groupView || root.index === 0
    readonly property bool isLast: !groupView || root.index === groupView.count - 1
    readonly property bool touchesLeft: !groupView || groupVertical || (groupMirrored ? isLast : isFirst)
    readonly property bool touchesRight: !groupView || groupVertical || (groupMirrored ? isFirst : isLast)
    readonly property bool touchesTop: !groupView || !groupVertical || isFirst
    readonly property bool touchesBottom: !groupView || !groupVertical || isLast
    // Windows 10's popup has no border: a card touching the popup's side is
    // lit, and padded, from the popup's very edge, across the frame's
    // margin (none on the side touching the taskbar or the screen's edge:
    // FloatingToolTipDialog's removeBorderStrategy).
    readonly property var popupWindow: toolTipDelegate.popupWindow
    function frameInset(padding: real): int {
        return Math.round(padding);
    }
    readonly property int padLeft: cardPadding - (root.thumbnailMode && touchesLeft ? frameInset(popupWindow?.leftPadding ?? 0) : 0)
    readonly property int padRight: cardPadding - (root.thumbnailMode && touchesRight ? frameInset(popupWindow?.rightPadding ?? 0) : 0)
    readonly property int padTop: cardPadding - (root.thumbnailMode && touchesTop ? frameInset(popupWindow?.topPadding ?? 0) : 0)
    readonly property int padBottom: cardPadding - (root.thumbnailMode && touchesBottom ? frameInset(popupWindow?.bottomPadding ?? 0) : 0)
    readonly property real thumbnailAspect: {
        // The real picture, once it plays. (Read through its own type: as
        // an Item, compiled QML finds no streamSize and the card kept the
        // window's geometry, letterboxing a picture of another shape.)
        const stream = (pipeWireLoader.item as PipeWireThumbnail)?.streamSize;
        if (stream && stream.width > 0 && stream.height > 0) {
            return stream.width / stream.height;
        }
        if (windowGeometry.width > 0 && windowGeometry.height > 0) {
            return windowGeometry.width / windowGeometry.height;
        }
        return 16 / 9;
    }
    readonly property int thumbnailWidth: Math.round(Math.max(toolTipDelegate.thumbnailMinimumWidth,
        Math.min(toolTipDelegate.thumbnailMaximumWidth, toolTipDelegate.thumbnailHeight * thumbnailAspect)))

    implicitWidth: root.thumbnailMode
        ? thumbnailWidth + padLeft + padRight
        : contentColumn.implicitWidth
    implicitHeight: contentColumn.implicitHeight + padTop + padBottom

    ListView.onPooled: width = height = 0
    ListView.onReused: width = height = undefined

    readonly property string title: {
        if (!toolTipDelegate.isWin) {
            return toolTipDelegate.genericName;
        }

        let text = display;
        if (toolTipDelegate.isGroup && text === "") {
            return "";
        }

        if (!text.match(/\s+(—|-|–)/)) {
            return text;
        }

        text = `${(text.match(/.*(?=\s+(—|-|–))/) || [""])[0]}${(text.match(/<\d+>/) || [""]).pop()}`;

        if (text === "") {
            text = "—";
        }
        return text;
    }

    // Chromium keeps a "Stopped" MPRIS player after any tab played audio, with
    // no track title and its own logo as album art. "".includes() is true for
    // every title, so that logo covered every Chromium thumbnail. Require a
    // real track on a player that is not stopped (fix from the lofcz fork).
    readonly property bool titleIncludesTrack: {
        const player = toolTipDelegate.playerData;
        const track = player?.track ?? "";
        return player !== null && player.playbackStatus !== Mpris.PlaybackStatus.Stopped
            && track.length > 0 && title.includes(track);
    }

    // Tile-wide hover tracker — passive (no button grabbing), so the existing
    // ToolTipWindowMouseArea clicks/hover pass through untouched. Drives the
    // close button visibility so the X only shows when hovering this tile.
    HoverHandler { id: tileHover }
    // The card is hovered anywhere it is lit: over this item, over the lit
    // frame margin around it (edgeHover), or over the part of the close
    // button that reaches into that margin (closeHover).
    readonly property bool cardHovered: tileHover.hovered || edgeHover.hovered || closeHover.hovered

    // The preview under the pointer is lit as a whole card, title included,
    // and right up to the popup's edge: where the card meets the popup's
    // frame, the frame's margin is lit too. Windows 10: square corners and
    // no border, like the popup; cards 1 px apart. The whole lit card is
    // clickable (cardMouseArea). It lives in the popup's contentItem, above
    // the frame and below the cards (the tooltip delegate has z: 1), so
    // clicks on a card's title or padding fall through to it.
    Rectangle {
        id: cardHighlight

        readonly property var popup: toolTipDelegate.popupWindow
        // Lit to the popup's edge: no border is kept, and square corners.
        readonly property int frameBorder: 0
        readonly property int cornerRadius: 0
        readonly property bool pressed: cardMouseArea.containsPress
        readonly property rect area: {
            // Recomputed whenever the card moves, scrolls or is hovered.
            const view = root.ListView.view;
            const deps = [root.x, root.y, root.width, root.height, root.cardHovered,
                          view?.contentX, view?.contentY, popup?.width, popup?.height];
            if (!popup || !popup.contentItem) {
                return Qt.rect(0, 0, root.width, root.height);
            }
            const p = root.mapToItem(popup.contentItem, 0, 0);
            const w = popup.width, h = popup.height;
            let l = p.x, t = p.y, r = p.x + root.width, b = p.y + root.height;
            // The border each side keeps (none where the frame is removed).
            const bl = popup.leftPadding > 0 ? frameBorder : 0, bt = popup.topPadding > 0 ? frameBorder : 0;
            const br = popup.rightPadding > 0 ? frameBorder : 0, bb = popup.bottomPadding > 0 ? frameBorder : 0;
            if (l <= popup.leftPadding + 1) l = bl;
            if (t <= popup.topPadding + 1) t = bt;
            if (r >= w - popup.rightPadding - 1) r = w - br;
            if (b >= h - popup.bottomPadding - 1) b = h - bb;
            l = Math.max(l, bl); t = Math.max(t, bt);
            r = Math.min(r, w - br); b = Math.min(b, h - bb);
            return Qt.rect(l, t, Math.max(0, r - l), Math.max(0, b - t));
        }

        parent: popup?.contentItem ?? root
        z: 0.5
        x: area.x
        y: area.y
        width: area.width
        height: area.height
        visible: popup !== null && root.thumbnailMode && root.visible && root.width > 0
        readonly property bool hovered: root.cardHovered
        opacity: hovered || root.isActiveWindow ? 1 : 0
        // Windows 10 lights cards with white, over its own popup grey
        // (ToolTipDelegate.qml): hovered 10% dark / 19% light, the active
        // window's card half that even when not hovered (measured dark).
        readonly property real strength: toolTipDelegate.lightTheme ? 0.185 : 0.10
        color: Qt.alpha("white", pressed ? strength * 1.6 : hovered ? strength : strength / 2)

        readonly property bool atLeft: popup ? area.x <= frameBorder : false
        readonly property bool atTop: popup ? area.y <= frameBorder : false
        readonly property bool atRight: popup ? area.x + area.width >= popup.width - frameBorder : false
        readonly property bool atBottom: popup ? area.y + area.height >= popup.height - frameBorder : false
        // (Corners are square, so these only matter to a theme with radii.)
        topLeftRadius: atLeft && atTop ? cornerRadius : 0
        topRightRadius: atRight && atTop ? cornerRadius : 0
        bottomLeftRadius: atLeft && atBottom ? cornerRadius : 0
        bottomRightRadius: atRight && atBottom ? cornerRadius : 0

        // The lit frame margin counts as the card.
        HoverHandler { id: edgeHover }

        // Click, middle-click or right-click anywhere on the card, as on
        // Windows 10 (upstream: only the thumbnail).
        ToolTipWindowMouseArea {
            id: cardMouseArea
            anchors.fill: parent
            rootTask: toolTipDelegate.parentTask
            modelIndex: root.submodelIndex
            winId: thumbnailSourceItem.winId
        }
    }

    // Close button, Windows 10: a 32 px square flush in the lit card's
    // top-right corner, shown while the card is hovered (width 0 otherwise,
    // so the title spans the row). Transparent, red under the pointer, light
    // red pressed; a thin 12 px cross. It lives in the popup's contentItem
    // above the cards, placed from cardHighlight: inside the title row it
    // reached into the popup's frame, where Qt delivers no events to a
    // layout's children (the top and right 8 px ignored the pointer).
    Item {
        id: closeButton
        parent: cardHighlight.parent
        z: 2
        x: cardHighlight.x + cardHighlight.width - width
        y: cardHighlight.y
        width: root.cardHovered ? toolTipDelegate.headerBand : 0
        height: toolTipDelegate.headerBand
        visible: cardHighlight.visible
        enabled: root.cardHovered
        clip: true

        HoverHandler { id: closeHover }

        property bool hovered: closeMouseArea.containsMouse
        property bool pressed: closeMouseArea.containsPress

        MouseArea {
            id: closeMouseArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.ArrowCursor
            onClicked: {
                tasks.cancelHighlightWindows();
                tasksModel.requestClose(root.submodelIndex);
            }
            PlasmaComponents3.ToolTip.text: i18nc("@info:tooltip Close this window", "Close window")
            PlasmaComponents3.ToolTip.visible: closeMouseArea.containsMouse
            PlasmaComponents3.ToolTip.delay: Kirigami.Units.toolTipDelay
        }

        Rectangle {
            anchors.fill: parent
            // #E81123 at 80%: #C61A28 over a dark card, #E93D4B
            // over a light one, as measured.
            color: closeButton.pressed
                ? "#F1707A"
                : closeButton.hovered
                    ? Qt.alpha("#E81123", 0.8)
                    : "transparent"
        }

        Repeater {
            model: [45, -45]
            Rectangle {
                required property int modelData
                anchors.centerIn: parent
                width: Math.round(12 * Math.SQRT2)
                height: 1
                rotation: modelData
                antialiasing: true
                color: closeButton.hovered || closeButton.pressed
                    ? "white"
                    : Kirigami.Theme.textColor
            }
        }
    }

    // Make the header clickable if image tooltips are disabled. These overlay
    // the header but live outside contentColumn: anchoring items that a
    // layout manages is undefined behaviour (Qt warns on every tooltip).
    // Declared before contentColumn so they stack below the header's buttons.
    Loader {
        id: headerHoverHandler
        active: (root.index !== -1) && !Plasmoid.configuration.showToolTips
        x: contentColumn.x + headerItem.x
        y: contentColumn.y + headerItem.y
        width: headerItem.width
        height: headerItem.height
        sourceComponent: ToolTipWindowMouseArea {
            rootTask: toolTipDelegate.parentTask
            modelIndex: root.submodelIndex
            winId: thumbnailSourceItem.winId
        }
    }

    PlasmaExtras.Highlight {
        id: headerHoverHighlight
        x: headerHoverHandler.x
        y: headerHoverHandler.y
        width: headerHoverHandler.width
        height: headerHoverHandler.height
        visible: (headerHoverHandler.item as MouseArea)?.containsMouse ?? false
        pressed: (headerHoverHandler.item as MouseArea)?.containsPress ?? false
        hovered: true
    }

    ColumnLayout {
        id: contentColumn
        anchors.fill: parent
        anchors.leftMargin: root.padLeft
        anchors.rightMargin: root.padRight
        anchors.topMargin: root.padTop
        anchors.bottomMargin: root.padBottom
        spacing: root.thumbnailMode ? 0 : Kirigami.Units.smallSpacing

        // ── Header: title spans full width, icon/close buttons positioned inside it ──
        RowLayout {
            id: headerItem
            Layout.fillWidth: true
            Layout.maximumWidth: toolTipDelegate.tooltipInstanceMaximumWidth
            Layout.alignment: Qt.AlignVCenter
            Layout.margins: root.thumbnailMode ? 0 : Kirigami.Units.gridUnit / 2
            // Windows 10 at 100%: the title is centred in the card's top
            // 32 px (the close button's height): cardPadding above this
            // 16 px row, cardPadding below it, and the thumbnail starts 1 px
            // below that band (33 px from the card's top).
            Layout.bottomMargin: root.thumbnailMode ? root.cardPadding + 1 : Kirigami.Units.gridUnit / 2
            Layout.preferredHeight: root.thumbnailMode ? toolTipDelegate.headerBand - 2 * root.cardPadding : -1
            Layout.maximumHeight: root.thumbnailMode ? toolTipDelegate.headerBand - 2 * root.cardPadding : -1
            spacing: root.thumbnailMode ? Kirigami.Units.smallSpacing * 2 : 0

            // App icon — shown in thumbnail mode
            Kirigami.Icon {
                id: appIcon
                source: toolTipDelegate.icon
                Layout.preferredWidth: Kirigami.Units.iconSizes.small
                Layout.preferredHeight: Kirigami.Units.iconSizes.small
                Layout.alignment: Qt.AlignVCenter
                visible: root.thumbnailMode
            }

            // Full-width text wrapper: title spans the whole available width,
            // icon and close button are anchored on top of it.
            Item {
                id: textWrapper
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.alignment: Qt.AlignVCenter
                implicitHeight: textColumn.implicitHeight

                ColumnLayout {
                    id: textColumn
                    anchors {
                        left: parent.left
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                        // The close button covers the band's last 32 px, cardPadding
                        // of which lie past this row's end.
                        rightMargin: closeButton.visible
                            ? (closeButton.width > 0 ? closeButton.width - root.cardPadding + Kirigami.Units.smallSpacing * 2 : 0)
                            : (countBadge.visible ? countBadge.width + Kirigami.Units.smallSpacing : 0)
                    }
                    spacing: 0

                    // app name — hidden in thumbnail mode
                    PlasmaComponents3.Label {
                        id: appNameHeading
                        maximumLineCount: 1
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: toolTipDelegate.appName
                        color: Kirigami.Theme.textColor
                        opacity: root.index === 0 ? 1 : 0
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize
                        visible: (text.length !== 0)
                            && (root.orientation === ListView.Horizontal || root.index === 0)
                            && !root.thumbnailMode
                        textFormat: Text.PlainText
                    }
                    // window title
                    PlasmaComponents3.Label {
                        id: winTitle
                        Layout.fillWidth: true
                        Layout.topMargin: root.thumbnailMode ? 0 : Kirigami.Units.smallSpacing
                        Layout.bottomMargin: root.thumbnailMode ? 0 : Kirigami.Units.smallSpacing
                        Layout.preferredHeight: root.thumbnailMode
                            ? implicitHeight
                            : (root.orientation === ListView.Horizontal && lineCount === 1
                                ? implicitHeight * 2
                                : implicitHeight)
                        maximumLineCount: root.thumbnailMode ? 1 : 2
                        wrapMode: root.thumbnailMode ? Text.NoWrap : Text.Wrap
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignLeft
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize
                        property bool somethingVisible: (thumbnailSourceItem.visible ||
                            appNameHeading.visible || subtext.visible)
                        text: (!root.thumbnailMode && root.title === appNameHeading.text && somethingVisible)
                              ? "" : root.title
                        color: Kirigami.Theme.textColor
                        // Windows 10 marks the active window's card (cardHighlight), not its title.
                        font.bold: !root.thumbnailMode && root.isActiveWindow && toolTipDelegate.isGroup
                        visible: root.orientation === ListView.Horizontal || text.length !== 0
                        textFormat: Text.PlainText
                    }
                    // subtext
                    PlasmaComponents3.Label {
                        id: subtext
                        Layout.fillWidth: true
                        Layout.preferredHeight: root.orientation === ListView.Horizontal && lineCount === 1
                            ? implicitHeight * 2
                            : implicitHeight
                        maximumLineCount: 2
                        wrapMode: Text.Wrap
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignVCenter
                        text: toolTipDelegate.isWin ? root.generateSubText() : ""
                        color: Kirigami.Theme.textColor
                        opacity: 0.7
                        visible: !root.thumbnailMode && text.length !== 0 && text !== appNameHeading.text
                        textFormat: Text.PlainText
                    }
                }

                // Count badge — only in non-thumbnail mode
                Item {
                    id: countBadge
                    anchors {
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                    }
                    width: Kirigami.Units.iconSizes.smallMedium
                    height: Kirigami.Units.iconSizes.smallMedium
                    visible: !root.thumbnailMode && root.index === 0 && toolTipDelegate.smartLauncherCountVisible

                    Kirigami.Badge {
                        anchors.centerIn: parent
                        text: toolTipDelegate.smartLauncherCount
                    }
                }

            }
        }

        // ── Thumbnail container ──
        Item {
            id: thumbnailSourceItem

            readonly property real thumbnailImplicitWidth: {
                if (!root.thumbnailMode) return 0
                return toolTipDelegate.tooltipInstanceMaximumWidth
            }

            // Window-shaped. All previews share one height (a group's row
            // stays even); a window wider than 16:9 is letterboxed.
            Layout.preferredWidth: root.thumbnailWidth
            Layout.preferredHeight: toolTipDelegate.thumbnailHeight
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 0

            clip: true
            visible: root.thumbnailMode

            readonly property /*undefined|WId where WId = int|string*/ var winId:
                toolTipDelegate.isWin ? toolTipDelegate.windows[root.index] : undefined

            Rectangle {
                id: thumbnailClip
                anchors.fill: parent
                radius: Kirigami.Units.smallSpacing * 2
                color: "transparent"
                visible: false
            }

            Loader {
                id: pipeWireLoader
                anchors.fill: thumbnailArea
                anchors.margins: 0

                active: Plasmoid.configuration.showToolTips
                    && !toolTipDelegate.isLauncher
                    && !albumArtImage.visible
                    && root.index !== -1
                asynchronous: true
                source: "PipeWireThumbnail.qml"
            }

            Loader {
                active: Plasmoid.configuration.showToolTips
                    && albumArtImage.visible
                    && albumArtImage.status === Image.Ready
                    && root.index !== -1
                asynchronous: true
                visible: active
                anchors.centerIn: thumbnailArea

                sourceComponent: ShaderEffect {
                    id: albumArtBackground
                    readonly property Image source: albumArtImage

                    readonly property real scaleFactor: Math.max(thumbnailArea.width / source.paintedWidth, thumbnailArea.height / source.paintedHeight)
                    width: Math.round(source.paintedWidth * scaleFactor)
                    height: Math.round(source.paintedHeight * scaleFactor)
                    layer.enabled: true
                    opacity: 0.25
                    layer.effect: GE.FastBlur {
                        source: albumArtBackground
                        anchors.fill: source
                        radius: 30
                    }
                }
            }

            Image {
                id: albumArtImage
                readonly property bool available: (status === Image.Ready || status === Image.Loading)
                    && (!(toolTipDelegate.isGroup || backend.applicationCategories(launcherUrl).includes("WebBrowser")) || root.titleIncludesTrack)

                anchors.fill: thumbnailArea
                anchors.margins: 1
                sourceSize: Qt.size(parent.width, parent.height)

                asynchronous: true
                retainWhileLoading: true
                source: toolTipDelegate.playerData?.artUrl ?? ""
                fillMode: Image.PreserveAspectFit
                visible: available
            }

            // The picture's area (clicks go to the card's cardMouseArea).
            Item {
                id: thumbnailArea
                anchors.fill: parent
            }
        }

        // Windows 10's thumbnail toolbar, on the player's window only: the
        // one whose title names the track, else the first (upstream's rule).
        // Centred, 8 px under the preview and 10 px above the card's end
        // (measured in the VM).
        // A row of cards keeps one height (Windows 10; the popup takes its
        // height from one card): the others keep the toolbar's band empty.
        Loader {
            id: playerController

            readonly property bool groupHasControls: (toolTipDelegate.parentTask?.tooltipControlsEnabled ?? false)
                && toolTipDelegate.playerData !== null

            active: groupHasControls
                && (root.hasTrackInATitle ? root.titleIncludesTrack : root.index === 0)
            visible: active || (groupHasControls && root.groupView !== null && !root.groupVertical)
            Layout.preferredHeight: 27
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: root.thumbnailMode ? 8 : 0
            Layout.bottomMargin: root.thumbnailMode ? 2 : 0

            sourceComponent: PlayerController {
                player: toolTipDelegate.playerData
            }
        }
    }

    function generateSubText(): string {
        const subTextEntries = [];

        if (!Plasmoid.configuration.showOnlyCurrentDesktop && virtualDesktopInfo.numberOfDesktops > 1) {
            if (!isOnAllVirtualDesktops && virtualDesktops.length > 0) {
                const virtualDesktopNameList = virtualDesktops.map(virtualDesktop => {
                    const index = virtualDesktopInfo.desktopIds.indexOf(virtualDesktop);
                    return virtualDesktopInfo.desktopNames[index];
                });

                subTextEntries.push(i18nc("Comma-separated list of desktops", "On %1",
                    virtualDesktopNameList.join(", ")));
            } else if (isOnAllVirtualDesktops) {
                subTextEntries.push(i18nc("Comma-separated list of desktops", "Pinned to all desktops"));
            }
        }

        if (activities.length === 0 && activityInfo.numberOfRunningActivities > 1) {
            subTextEntries.push(i18nc("Which virtual desktop a window is currently on",
                "Available on all activities"));
        } else if (activities.length > 0) {
            const activityNames = activities
                .filter(activity => activity !== activityInfo.currentActivity)
                .map(activity => activityInfo.activityName(activity))
                .filter(activityName => activityName !== "");

            if (Plasmoid.configuration.showOnlyCurrentActivity) {
                if (activityNames.length > 0) {
                    subTextEntries.push(i18nc("Activities a window is currently on (apart from the current one)",
                        "Also available on %1", activityNames.join(", ")));
                }
            } else if (activityNames.length > 0) {
                subTextEntries.push(i18nc("Which activities a window is currently on",
                    "Available on %1", activityNames.join(", ")));
            }
        }

        return subTextEntries.join("\n");
    }
}
