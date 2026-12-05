/*
    Windows Modern — Alt+Tab switcher view

    Windows 10's Alt+Tab, measured in a Windows 10 22H2 VM at 100% on a
    1920 x 1080 screen:
    - a flat dark backdrop (#181818 at 85%, no blur, no border or
      corners) centred above the taskbar, 27 px around the thumbnails
      (29 px above the first row's headers);
    - every thumbnail has the same height and keeps its window's aspect
      ratio; above it a 24 px header row (icon, title 28 px in, close
      button), 4 px from the thumbnail;
    - thumbnails 12 px apart, rows 16 px apart (thumbnail to header);
    - as large as possible, up to 30% of the screen's height (324 px):
      two windows get 324 px, seven 240 px in rows of 3 and 4, twelve
      156 px in two rows of 6. The thumbnails fit 1446 px of width and
      about 53% of the height; a row holds as many as fit, the earlier
      rows hold fewer, and every row is centred;
    - the selected window: a 2 px white frame 4 px around its header
      and thumbnail; a hovered one: a 2 px #C5C5C5 frame around its
      thumbnail, with a black line on the thumbnail's edge;
    - the close button (24 px, 12 px cross) shows on the hovered window
      only, and turns red (#BF1321 on the backdrop) when hovered;
    - closing a window from the switcher (recorded at ~20 ms resolution,
      closing the left, middle and right one of four): its thumbnail goes
      at once, its header stays ~90 ms then fades out over ~100 ms; when
      the header is mostly faded (~160 ms) the others slide into place and
      the backdrop shrinks around its centre, together, on Windows'
      decelerate curve (cubic-bezier(0.1, 0.9, 0.2, 1)) over ~350 ms.
      Thumbnails keep their size.
    KWin rebuilds its whole window list when one closes; the cards come
    from our own list of window ids instead (shown), updated by
    difference, so the other cards and their live thumbnails are never
    recreated (a new thumbnail is blank for a frame: everything flashed).
    Windows 10's switcher is dark whatever the colour mode, so the
    colours are fixed.

    SPDX-FileCopyrightText: 2026 Jeysef <jeysef@users.noreply.github.com>
    SPDX-License-Identifier: GPL-3.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kwin as KWin

FocusScope {
    id: root

    // The KWin.TabBoxSwitcher: provides model, currentIndex.
    required property var tabBox
    property rect screenGeometry
    // Translated by main.qml, so this file has no i18n dependency and can be
    // previewed outside KWin (see tests/windowswitcher/).
    property string closeText: "Close"
    property string emptyText: "No open windows"

    // ── Metrics (Windows 10 at 100%, scaled with the font) ──
    readonly property real unit: Kirigami.Units.gridUnit / 18
    readonly property int sidePadding: Math.round(27 * unit)
    readonly property int topPadding: Math.round(29 * unit)
    readonly property int columnGap: Math.round(12 * unit)
    readonly property int rowGap: Math.round(16 * unit)
    readonly property int buttonSize: Math.round(24 * unit)
    readonly property int headerHeight: buttonSize + Math.round(4 * unit)
    readonly property int titleIndent: Math.round(28 * unit)
    // The selected window's frame: its width, and its distance from the
    // header and thumbnail.
    readonly property int frameWidth: Math.max(1, Math.round(2 * unit))
    readonly property int frameGap: Math.round(4 * unit)
    readonly property int frameOutset: frameWidth + frameGap

    // Thumbnail height limits, and the room the thumbnails may take.
    readonly property int maxThumbnailHeight: Math.round(screenGeometry.height * 0.3)
    readonly property int minThumbnailHeight: Math.max(Math.round(48 * unit), Math.round(screenGeometry.height * 0.06))
    readonly property int maxRowWidth: Math.max(maxThumbnailHeight, Math.round(screenGeometry.width * 0.753))
    readonly property int maxRowsHeight: Math.max(maxThumbnailHeight + headerHeight, Math.round(screenGeometry.height * 0.53))
    // Windows takes the fewest rows whose thumbnails are at least this
    // tall: four windows stay in one row (238 px) though two rows would
    // be larger (250 px); seven wrap (one row: 133 px), twelve take two
    // rows of 156 px. Measured bounds: above 133, at most 156 px.
    readonly property int preferredMinThumbnailHeight: Math.round(screenGeometry.height * 0.13)

    // Animate layout changes (a window closed from the switcher); off
    // until the first layout, so the switcher opens in place. Tests
    // turn it off.
    property bool animated: true
    property bool settled: false
    readonly property bool animating: animated && settled
    // Closing, as recorded in Windows 10 (see the top of this file).
    readonly property int closeHoldDuration: 90
    readonly property int closeFadeDuration: 100
    readonly property int slideDelay: 160
    readonly property int animationDuration: 350
    readonly property var decelerate: [0.1, 0.9, 0.2, 1, 1, 1]
    // When a window was last closed from the switcher: the slide waits
    // for slideDelay after it.
    property real closeRequestedAt: 0
    // The windows of the last layout, by window id.
    property var laidOutKeys: ({})

    function closeWindow(card) {
        if (card.sourceIndex < 0) {
            return;
        }
        closeRequestedAt = Date.now();
        card.closing = true;
        tabBox.model.close(card.sourceIndex);
    }

    // ── Our own list of the windows (by window id) ──
    // source mirrors KWin's model with plain objects; shown holds the
    // window ids the cards are made from, changed only by difference.
    property var sourceByKey: ({})
    property var cardBySource: ({})    // KWin index -> card

    Instantiator {
        id: source
        model: root.tabBox.model
        delegate: QtObject {
            required property int index
            required property var model
            readonly property string key: String(model.windowId)
            readonly property string caption: model.caption ?? ""
            readonly property var icon: model.icon
            readonly property var windowId: model.windowId
            readonly property bool closeable: model.closeable ?? false
        }
        onObjectAdded: syncTimer.restart()
        onObjectRemoved: syncTimer.restart()
    }

    ListModel {
        id: shown
    }

    Timer {
        id: syncTimer
        interval: 0
        onTriggered: root.sync()
    }

    function indexOfShown(key) {
        for (let i = 0; i < shown.count; ++i) {
            if (shown.get(i).key === key) {
                return i;
            }
        }
        return -1;
    }

    function sync() {
        const map = {};
        const order = [];
        for (let i = 0; i < source.count; ++i) {
            const o = source.objectAt(i);
            if (o && map[o.key] === undefined) {
                map[o.key] = o;
                order.push(o.key);
            }
        }
        sourceByKey = map;
        if (order.length === 0) {
            settled = false;
            laidOutKeys = {};
        }
        // Windows that are gone: faded out by their card, then removed
        // (at once when not animating).
        for (let i = shown.count - 1; i >= 0; --i) {
            if (map[shown.get(i).key] === undefined && !animating) {
                shown.remove(i);
            }
        }
        // The others in KWin's order, ghosts left where they are.
        let pos = 0;
        for (const key of order) {
            while (pos < shown.count && map[shown.get(pos).key] === undefined) {
                ++pos;
            }
            const cur = indexOfShown(key);
            if (cur === -1) {
                shown.insert(pos, { key: key });
            } else if (cur !== pos) {
                shown.move(cur, pos, 1);
            }
            ++pos;
        }
        scheduleRelayout();
    }

    function removeGhost(key) {
        const i = indexOfShown(key);
        if (i !== -1 && sourceByKey[key] === undefined) {
            shown.remove(i);
        }
    }

    // ── Colours (measured; dark in both colour modes) ──
    readonly property color backdropColor: Qt.rgba(24 / 255, 24 / 255, 24 / 255, 0.85)
    readonly property color textColor: "white"
    readonly property color selectedFrameColor: "white"
    readonly property color hoverFrameColor: "#C5C5C5"
    readonly property color closeHoverColor: "#BF1321"

    // ── Layout (computed in relayout()) ──
    property int thumbnailHeight: maxThumbnailHeight
    property int contentWidth: 0    // the rows, plus room for the frames
    property int contentHeight: 0
    property var rows: []           // rows[r] = [card indices]
    property var rowOfIndex: []     // rowOfIndex[i] = r

    readonly property int count: source.count
    readonly property int currentIndex: tabBox.currentIndex

    // The backdrop's size. main.qml gives the view the whole work area
    // (a transparent window that never moves or resizes, so animating
    // the backdrop cannot jitter); the backdrop is centred in it.
    // Alone (tests, previews), the view is the backdrop's size.
    readonly property int backdropWidth: (count === 0 ? Kirigami.Units.gridUnit * 16 : contentWidth - 2 * frameOutset) + sidePadding * 2
    readonly property int backdropHeight: count === 0 ? Kirigami.Units.gridUnit * 6
        : Math.min(contentHeight, maxRowsHeight + 2 * frameOutset) - 2 * frameOutset + topPadding + sidePadding
    implicitWidth: backdropWidth
    implicitHeight: backdropHeight

    // Width of a thumbnail of the given ratio at height h.
    function thumbnailWidth(ratio, h) {
        return Math.round(h * Math.max(0.5, Math.min(3, ratio)));
    }

    // Splits the cards into rows of at most maxRowWidth, filled from the
    // end: the earlier rows hold fewer (Windows: seven windows in rows
    // of 3 and 4). Returns { rows: [[indices]], widths: [px] }.
    function packRows(ratios, h) {
        const rowsFromEnd = [];
        const widths = [];
        let row = [];
        let width = 0;
        for (let i = ratios.length - 1; i >= 0; --i) {
            const w = thumbnailWidth(ratios[i], h);
            if (row.length > 0 && width + columnGap + w > maxRowWidth) {
                rowsFromEnd.push(row);
                widths.push(width);
                row = [];
                width = 0;
            }
            width += (row.length > 0 ? columnGap : 0) + w;
            row.unshift(i);
        }
        if (row.length > 0) {
            rowsFromEnd.push(row);
            widths.push(width);
        }
        return { rows: rowsFromEnd.reverse(), widths: widths.reverse() };
    }

    function rowsHeight(rowCount, h) {
        return rowCount * (headerHeight + h) + Math.max(0, rowCount - 1) * rowGap;
    }

    function relayout() {
        // The cards of windows that are still there, in KWin's order.
        const live = [];
        for (let i = 0; i < cards.count; ++i) {
            const card = cards.itemAt(i);
            if (card && !card.gone) {
                live.push(card);
            }
        }
        const ratios = live.map(card => card.ratio);

        // For each row count, the largest thumbnails that fit (fewer rows
        // need smaller ones); then the fewest rows that keep them at least
        // preferredMinThumbnailHeight, else the largest. Below the
        // smallest height, scroll.
        let best = null;        // largest that fits
        let preferred = null;   // fewest rows, tall enough
        const seenRows = {};
        for (let h = maxThumbnailHeight; h >= minThumbnailHeight; --h) {
            const packed = packRows(ratios, h);
            const n = packed.rows.length;
            if (seenRows[n] || rowsHeight(n, h) > maxRowsHeight || packed.widths.some(w => w > maxRowWidth)) {
                continue;
            }
            seenRows[n] = true;
            const candidate = { h: h, packed: packed };
            best = best ?? candidate;
            if (h >= preferredMinThumbnailHeight && (preferred === null || n < preferred.packed.rows.length)) {
                preferred = candidate;
            }
        }
        let chosen = preferred ?? best
            ?? { h: minThumbnailHeight, packed: packRows(ratios, minThumbnailHeight) };
        // A window closed while the switcher is open: Windows keeps the
        // thumbnails' size and only moves them.
        const keys = {};
        for (const card of live) {
            keys[card.key] = true;
        }
        // No new window since the last layout (one closed, or the closed
        // one's card just went): keep the size.
        const noneAdded = live.every(card => laidOutKeys[card.key]);
        if (settled && noneAdded) {
            chosen = { h: thumbnailHeight, packed: packRows(ratios, thumbnailHeight) };
        }
        laidOutKeys = keys;
        const h = chosen.h;
        const packed = chosen.packed;
        thumbnailHeight = h;

        const widest = Math.max(0, ...packed.widths);
        const newRows = [];
        const newRowOf = [];
        const bySource = {};
        for (let r = 0; r < packed.rows.length; ++r) {
            let x = frameOutset + Math.round((widest - packed.widths[r]) / 2);
            const y = frameOutset + r * (headerHeight + h + rowGap);
            const row = [];
            for (const i of packed.rows[r]) {
                const card = live[i];
                card.x = x;     // a new card is placed, a placed one slides
                card.y = y;
                card.placed = true;
                x += thumbnailWidth(ratios[i], h) + columnGap;
                row.push(card.sourceIndex);
                newRowOf[card.sourceIndex] = r;
                bySource[card.sourceIndex] = card;
            }
            newRows.push(row);
        }
        rows = newRows;
        rowOfIndex = newRowOf;
        cardBySource = bySource;
        contentWidth = widest + 2 * frameOutset;
        contentHeight = rowsHeight(packed.rows.length, h) + 2 * frameOutset;
        ensureCurrentVisible();
        if (!settled && live.length > 0) {
            settleTimer.restart();
        }
    }

    // Animations start once the first layout is on screen.
    Timer {
        id: settleTimer
        interval: 50
        onTriggered: root.settled = true
    }
    // (No animations reset on count === 0 here: KWin's list is empty for a
    // moment on every close. sync() sees the settled state.)

    // Coalesces relayout requests. A Timer (unlike Qt.callLater) is destroyed
    // with the view, so a pending relayout never runs after KWin closes it.
    Timer {
        id: relayoutTimer
        interval: 0
        onTriggered: root.relayout()
    }

    // Just after a close from the switcher, the others move only once
    // the closed one's header has started to fade.
    function scheduleRelayout() {
        const wait = closeRequestedAt + slideDelay - Date.now();
        relayoutTimer.interval = animating && wait > 0 ? wait : 0;
        relayoutTimer.restart();
    }

    function ensureCurrentVisible() {
        const card = cardBySource[currentIndex];
        if (!card) {
            return;
        }
        const top = card.y - frameOutset;
        const bottom = card.y + card.height + frameOutset;
        if (top < flick.contentY) {
            flick.contentY = top;
        } else if (bottom > flick.contentY + flick.height) {
            flick.contentY = bottom - flick.height;
        }
    }

    // Up/Down: move to the card in the neighbouring row whose centre is
    // closest to the current card's centre (rows wrap around).
    function moveVertically(step) {
        if (rows.length < 2) {
            return;
        }
        const current = cardBySource[currentIndex];
        const r = rowOfIndex[currentIndex];
        if (!current || r === undefined) {
            return;
        }
        const target = rows[(r + step + rows.length) % rows.length];
        const centre = current.x + current.width / 2;
        let best = target[0];
        let bestDistance = Infinity;
        for (const i of target) {
            const card = cardBySource[i];
            const distance = Math.abs(card.x + card.width / 2 - centre);
            if (distance < bestDistance) {
                bestDistance = distance;
                best = i;
            }
        }
        tabBox.currentIndex = best;
    }

    onMaxRowWidthChanged: scheduleRelayout()
    onMaxRowsHeightChanged: scheduleRelayout()
    onHeaderHeightChanged: scheduleRelayout()
    onCurrentIndexChanged: ensureCurrentVisible()

    Keys.onPressed: event => {
        if (count === 0) {
            return;
        }
        if (event.key === Qt.Key_Left) {
            tabBox.currentIndex = (currentIndex - 1 + count) % count;
        } else if (event.key === Qt.Key_Right) {
            tabBox.currentIndex = (currentIndex + 1) % count;
        } else if (event.key === Qt.Key_Up) {
            moveVertically(-1);
        } else if (event.key === Qt.Key_Down) {
            moveVertically(1);
        } else {
            return;
        }
        event.accepted = true;
    }

    Rectangle {
        id: backdrop
        anchors.centerIn: parent
        width: root.backdropWidth
        height: root.backdropHeight
        color: root.backdropColor
        Behavior on width {
            enabled: root.animating
            NumberAnimation { duration: root.animationDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.decelerate }
        }
        Behavior on height {
            enabled: root.animating
            NumberAnimation { duration: root.animationDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.decelerate }
        }
    }

    // The cards, with room around them for the selected window's frame.
    Flickable {
        id: flick
        // Centred, so the cards stay put while the backdrop resizes.
        x: Math.round((root.width - width) / 2)
        y: Math.round(backdrop.y) + root.topPadding - root.frameOutset
        width: root.contentWidth
        height: Math.round(backdrop.height) - root.topPadding - root.sidePadding + 2 * root.frameOutset
        contentWidth: root.contentWidth
        contentHeight: root.contentHeight
        interactive: contentHeight > height
        clip: interactive
        boundsBehavior: Flickable.StopAtBounds

        Repeater {
            id: cards
            model: shown

            onItemAdded: root.scheduleRelayout()
            onItemRemoved: root.scheduleRelayout()

            // A card is the header and the thumbnail below it; frames are
            // drawn outside it.
            delegate: Item {
                id: card

                required property string key

                // The window's entry in KWin's list; null once it is gone.
                readonly property QtObject src: root.sourceByKey[key] ?? null
                readonly property int sourceIndex: src ? src.index : -1
                readonly property bool gone: src === null
                // Kept when the window goes, for the fading header.
                property string caption: ""
                property var icon: ""
                property var windowId: ""
                property bool closeable: false
                Binding on caption { when: card.src !== null; value: card.src?.caption ?? ""; restoreMode: Binding.RestoreNone }
                Binding on icon { when: card.src !== null; value: card.src?.icon; restoreMode: Binding.RestoreNone }
                Binding on windowId { when: card.src !== null; value: card.src?.windowId; restoreMode: Binding.RestoreNone }
                Binding on closeable { when: card.src !== null; value: card.src?.closeable ?? false; restoreMode: Binding.RestoreNone }

                readonly property bool isCurrent: !gone && sourceIndex === root.currentIndex
                // Closed from the switcher (or gone): the thumbnail goes at
                // once, the header stays, then fades; the card is removed
                // once faded and gone. If the window stays (it asked to save
                // a file), the card comes back.
                property bool closing: false
                readonly property bool leaving: closing || gone
                onLeavingChanged: {
                    if (leaving && root.animating) {
                        fadeOut.restart();
                        if (closing) {
                            stillThere.restart();
                        }
                    }
                }
                onGoneChanged: if (gone && opacity === 0) root.removeGhost(key)
                SequentialAnimation {
                    id: fadeOut
                    PauseAnimation { duration: root.closeHoldDuration }
                    NumberAnimation { target: card; property: "opacity"; to: 0; duration: root.closeFadeDuration }
                    ScriptAction { script: if (card.gone) root.removeGhost(card.key) }
                }
                Timer {
                    id: stillThere
                    interval: 1500
                    onTriggered: if (!card.gone) { fadeOut.stop(); card.closing = false; card.opacity = 1; }
                }

                // Set once relayout() has put the card in place: only moves
                // after that are animated.
                property bool placed: false
                readonly property bool hovered: cardHover.hovered && !leaving
                readonly property bool showClose: closeable
                    && typeof root.tabBox.model.close !== "undefined"
                    && hovered

                readonly property real ratio: (thumbnail.implicitWidth > 0 && thumbnail.implicitHeight > 0)
                    ? thumbnail.implicitWidth / thumbnail.implicitHeight : 16 / 9
                onRatioChanged: root.scheduleRelayout()

                width: root.thumbnailWidth(ratio, root.thumbnailHeight)
                height: root.headerHeight + root.thumbnailHeight

                // Slide and resize into place when the layout changes.
                Behavior on x {
                    enabled: root.animating && card.placed
                    NumberAnimation { duration: root.animationDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.decelerate }
                }
                Behavior on y {
                    enabled: root.animating && card.placed
                    NumberAnimation { duration: root.animationDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.decelerate }
                }
                Behavior on width {
                    enabled: root.animating && card.placed
                    NumberAnimation { duration: root.animationDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.decelerate }
                }
                Behavior on height {
                    enabled: root.animating && card.placed
                    NumberAnimation { duration: root.animationDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: root.decelerate }
                }

                Accessible.name: caption
                Accessible.role: Accessible.ListItem
                Accessible.selected: isCurrent

                // The selected window's frame, around header and thumbnail.
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -root.frameOutset
                    color: "transparent"
                    border.width: root.frameWidth
                    border.color: root.selectedFrameColor
                    visible: card.isCurrent
                }

                // Hover state for the whole card, frame included. A
                // HoverHandler (unlike a MouseArea) stays hovered while the
                // pointer is over the card's children, so the close button
                // does not flicker away when the pointer moves onto it.
                HoverHandler {
                    id: cardHover
                    margin: root.frameOutset
                }

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -root.frameOutset
                    enabled: !card.leaving
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.MiddleButton && card.closeable
                                && typeof root.tabBox.model.close !== "undefined") {
                            root.closeWindow(card);
                        } else if (mouse.button === Qt.LeftButton && card.sourceIndex >= 0) {
                            root.tabBox.model.activate(card.sourceIndex);
                        }
                    }
                }

                // ── Header: icon, title, close button ──
                Kirigami.Icon {
                    id: headerIcon
                    x: 0
                    y: 0
                    width: root.buttonSize
                    height: root.buttonSize
                    source: card.icon
                }

                PlasmaComponents3.Label {
                    x: root.titleIndent
                    width: (closeButton.visible ? closeButton.x - Math.round(4 * root.unit) : card.width) - x
                    height: root.buttonSize
                    verticalAlignment: Text.AlignVCenter
                    // Windows: 12 px Segoe UI (9 pt), cap height 8 px down.
                    font.pixelSize: Math.round(12 * root.unit)
                    text: card.caption
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    color: root.textColor
                }

                Rectangle {
                    id: closeButton
                    x: card.width - width
                    y: 0
                    width: root.buttonSize
                    height: width
                    radius: 0
                    visible: card.showClose
                    color: closeMouse.containsMouse ? root.closeHoverColor : "transparent"

                    // A 12 px cross of 1 px lines, centred.
                    Canvas {
                        anchors.fill: parent
                        onPaint: {
                            const ctx = getContext("2d");
                            ctx.reset();
                            ctx.strokeStyle = root.textColor;
                            ctx.lineWidth = 1.4 * root.unit;
                            const half = 6 * root.unit;
                            const c = width / 2;
                            ctx.beginPath();
                            ctx.moveTo(c - half, c - half);
                            ctx.lineTo(c + half, c + half);
                            ctx.moveTo(c + half, c - half);
                            ctx.lineTo(c - half, c + half);
                            ctx.stroke();
                        }
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.closeWindow(card)
                    }

                    Accessible.role: Accessible.Button
                    Accessible.name: root.closeText
                }

                // ── Live thumbnail, square corners ──
                Item {
                    id: preview
                    y: root.headerHeight
                    width: card.width
                    height: card.height - root.headerHeight

                    // Shown until (or instead of) the live thumbnail, e.g. for
                    // windows KWin cannot render a thumbnail for.
                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: Math.min(Kirigami.Units.iconSizes.huge, parent.height / 2)
                        height: width
                        source: card.icon
                    }

                    visible: !card.leaving

                    KWin.WindowThumbnail {
                        id: thumbnail
                        anchors.fill: parent
                        wId: card.windowId
                    }

                    // Hovered (and not selected): a black line on the
                    // thumbnail's edge and a light frame around it.
                    Rectangle {
                        anchors.fill: parent
                        color: "transparent"
                        border.width: 1
                        border.color: "black"
                        visible: card.hovered && !card.isCurrent
                    }
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -root.frameWidth
                        color: "transparent"
                        border.width: root.frameWidth
                        border.color: root.hoverFrameColor
                        visible: card.hovered && !card.isCurrent
                    }
                }
            }
        }
    }

    PlasmaComponents3.Label {
        anchors.centerIn: parent
        visible: root.count === 0
        text: root.emptyText
        color: root.textColor
    }
}
