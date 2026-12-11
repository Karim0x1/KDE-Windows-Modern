/*
    SPDX-FileCopyrightText: 2024 Karim

    SPDX-License-Identifier: GPL-2.0-or-later

    Search result list adapted from
    plasma-desktop/applets/kickoff/contents/ui/FullRepresentation.qml
    (SPDX-FileCopyrightText: 2011-2021 the Kickoff authors).
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras

import "win10"

/**
 * KRunner results, shown instead of the applications/favorites columns while
 * the user is searching. Right clicking a result opens the Kicker action menu.
 */
Item {
    id: root

    // Kicker.RunnerModel
    property var runnerModel: null
    // Kicker favorites model, used by the "Add to Favorites" action.
    property var favoritesModel: null
    // Shared AppActionMenu instance (owned by main.qml).
    property var actionMenu: null
    // The PlasmoidItem, used to close the popup once a result was launched.
    property var plasmoid: null

    /** Emitted when the user wants the search field to get the focus back. */
    signal searchFieldFocusRequested

    function closeLauncher() {
        if (root.plasmoid && root.plasmoid.hideOnWindowDeactivate) {
            root.plasmoid.expanded = false;
        }
    }

    /**
     * Result that is currently "selected": the hovered one when the mouse is
     * over the list, the current one otherwise. The highlight and the Return
     * key both use it, so what is highlighted is always what gets launched.
     */
    readonly property int activeIndex: resultsView.hoveredIndex >= 0 ? resultsView.hoveredIndex : resultsView.currentIndex

    // The underlying ListView (focus, current index, hover), exposed the same
    // way Kickoff's list views expose theirs.
    readonly property alias view: resultsView

    // Guards against a double activation: the Return key is both handled by the
    // search field and forwarded to this list.
    property double lastActivationTime: 0
    // Time of the last Return handling (see activateOnReturn).
    property double lastReturnHandlingTime: 0

    /** Selects a result (used by the mouse): the highlight then stays on it. */
    function select(index) {
        resultsView.hoveredIndex = index;
        resultsView.currentIndex = index;
    }

    /** Whether hover events are currently ignored (see resultsView.hoverBlocked). */
    readonly property alias hoverBlocked: resultsView.hoverBlocked

    /** Width taken by the scroll bar (0 when the results fit). Exposed for tests. */
    readonly property alias scrollBarSpace: scrollView.rightPadding

    // Timers of the hover arbitration (Kickoff's movedWithKeyboard/movedWithWheel,
    // plus the window during which a freshly changed result set is laid out). They
    // live on the root so that notePointerMoved() can cancel the scroll one.
    Timer {
        id: movedWithKeyboardTimer

        interval: 200
        onTriggered: resultsView.movedWithKeyboard = false
    }

    Timer {
        id: movedWithWheelTimer

        interval: 200
        onTriggered: resultsView.movedWithWheel = false
    }

    Timer {
        id: resultsSettledTimer

        // Long enough to cover the layout of the new rows (a frame or two) without
        // making hovering right after a search feel sluggish.
        interval: 250
        onTriggered: resultsView.resultsSettling = false
    }

    /**
     * Called by the rows when the pointer hovers (or moves over) them.
     *
     * Qt also sends hover events when the *content* moves under a stationary
     * pointer (rows appearing when a query finishes, list scrolling). Those must
     * not take the selection, hence the guard: the pointer is only in charge once
     * it really moved (see the HoverHandler of the list), and not while the
     * result set is still settling.
     */
    function hoverSelect(index) {
        if (resultsView.hoverBlocked) {
            return;
        }

        select(index);
    }

    /** Called by the rows when the pointer leaves them. */
    function hoverLeave() {
        if (resultsView.hoverBlocked) {
            return;
        }

        resultsView.hoveredIndex = -1;
    }

    /**
     * Called for every keyboard input (typing in the search field, arrows, page
     * keys).
     *
     * Source: applets/kickoff/contents/ui/KickoffListView.qml, where a key press
     * sets movedWithKeyboard and restarts a 200 ms timer.
     *
     * The hovered row is forgotten as well: activeIndex prefers hoveredIndex over
     * currentIndex, so a row the pointer merely rested on earlier would keep the
     * highlight (and Return would open it) even though the user only typed.
     */
    /**
     * Called when the query text changes (typing in the search field).
     *
     * currentIndex is bound to 0 in the ListView, but the first imperative
     * assignment (a hover, an arrow key) breaks that binding: a query typed after
     * the user had navigated therefore kept the old index, and Return opened that
     * row instead of the best match of the new query (KDE f04eb85d).
     */
    function noteQueryChanged() {
        noteKeyboardInput();
        resultsView.currentIndex = resultsView.count > 0 ? 0 : -1;
    }

    function noteKeyboardInput() {
        resultsView.pointerActive = false;
        resultsView.movedWithKeyboard = true;
        movedWithKeyboardTimer.restart();
        resultsView.hoveredIndex = -1;
    }

    /**
     * Called when the pointer really moved.
     *
     * Source: the same idea as Kickoff's delegates (hoverEnabled), but based on a
     * measurement: the *scene* position of a HoverHandler stays constant when the
     * layout moves under a stationary pointer (verified: point.position went from
     * 8,8 to 8,1 while point.scenePosition stayed at 8,8), so a change of the
     * scene position means a real movement.
     */
    function notePointerMoved() {
        resultsView.pointerActive = true;

        // A real movement supersedes the block raised by scrolling: that block only
        // exists for a pointer standing still while the rows move under it, and
        // waiting for it to expire made hovering right after a scroll sluggish.
        resultsView.movedWithWheel = false;
        movedWithWheelTimer.stop();
    }

    // ---------------------------------------------------------------------
    // Fast Return presses
    //
    // Adapted from KDE commit f04eb85deb73768759651e6d3fab7e61313a9b94
    // ("kickoff: better handling of fast return presses", BUG 519579): typing a
    // query and hitting Return immediately used to open the best match of a
    // previous (partial) query. Return is queued instead, and the launch happens
    // as soon as the results are meaningful.
    //
    // This relies on runnerModel.querying(), which stays true while the query is
    // debounced and while it runs (Kicker's runnermodel.cpp: m_queryingModels > 0
    // || m_queryTimer.isActive()), so a Return pressed in the same event loop turn
    // as the last keystroke is queued too. The launch itself targets
    // activeIndex, which is why the hover arbitration above has to be strict.
    // ---------------------------------------------------------------------
    readonly property string query: root.runnerModel ? root.runnerModel.query : ""

    // The current result item (typed as var: it is a delegate instance whose
    // own properties - displayName - cannot be known statically).
    readonly property var currentItem: resultsView.currentItem
    /** Whether a Return press is waiting for the results to settle. */
    readonly property bool launchPending: launchMatchTimer.running

    /** Whether the current result actually matches what was typed. */
    function currentItemMatchesQuery() {
        const item = root.currentItem;

        if (!item || root.query.length === 0) {
            return false;
        }

        return String(item.displayName ?? "").toLowerCase().includes(root.query.toLowerCase());
    }

    /**
     * Whether a Return press must wait: a query is running and the best match
     * does not contain what was typed yet, so it would launch the wrong result.
     */
    readonly property bool shouldQueueReturn: root.runnerModel !== null && root.runnerModel.querying && !root.currentItemMatchesQuery()

    /**
     * Handles Return/Enter on the results: launch now when it is safe, queue it
     * until the results are meaningful otherwise. A second Return launches
     * immediately.
     */
    function activateOnReturn() {
        // The Return key is handled by the search field and forwarded to the list
        // (Keys.forwardTo): when both run for the same press, the second call would
        // release the queue immediately and launch the previous best match. A real
        // second press comes much later than this window.
        const now = Date.now();

        if (now - root.lastReturnHandlingTime < 50) {
            return;
        }

        root.lastReturnHandlingTime = now;

        if (launchMatchTimer.running) {
            launchMatchTimer.stop();
            launchMatchTimer.triggered();
        } else if (root.shouldQueueReturn) {
            launchMatchTimer.start();
        } else {
            root.activateCurrent();
        }
    }

    /** Triggers the highlighted result. */
    function activateCurrent() {
        const index = root.activeIndex;

        if (!resultsView.model || index < 0 || index >= resultsView.count) {
            return false;
        }

        const now = Date.now();

        if (now - root.lastActivationTime < 250) {
            return false;
        }

        // A plain list model (tests, forwarding models) has no trigger().
        if (typeof resultsView.model.trigger !== "function") {
            return false;
        }

        root.lastActivationTime = now;

        if (resultsView.model.trigger(index, "", null)) {
            closeLauncher();
            return true;
        }

        return false;
    }

    // Whether the description of a result is shown next to its name. Off by
    // default (see contents/config/main.xml).
    property bool showDescriptions: false
    // Size of the row icons (the same setting as the applications list).
    property int rowIconSize: Kirigami.Units.iconSizes.smallMedium

    // i18n() is provided by the Plasma QML environment; fall back to the
    // untranslated string so that the component can also be instantiated
    // outside of plasmashell (tests).
    function tr(message) {
        return typeof i18n === "function" ? i18n(message) : message;
    }

    // The ScrollView wraps the list so that it adopts it as its content: as the
    // root of the component it created its own content item instead, which is
    // what made the scroll bar disappear from the search results.
    PlasmaComponents.ScrollView {
        id: scrollView

        anchors.fill: parent

        ListView {
            id: resultsView

            anchors.fill: parent
            // The ScrollView already reserves the width of its scroll bar in
            // rightPadding (and it is 0 when there is nothing to scroll).
            anchors.rightMargin: scrollView.rightPadding + Kirigami.Units.largeSpacing
            // Re-evaluated whenever the runner model count changes, which is what
            // makes the search view work reliably.
            model: root.runnerModel && root.runnerModel.count ? root.runnerModel.modelForRow(0) : null
            currentIndex: count > 0 ? 0 : -1
            spacing: Kirigami.Units.smallSpacing
            boundsBehavior: Flickable.StopAtBounds
            highlightFollowsCurrentItem: false
            keyNavigationEnabled: false

            property int hoveredIndex: -1

            // Hover arbitration. Source: applets/kickoff/contents/ui/KickoffListView.qml
            // (movedWithKeyboard, movedWithWheel and their 200 ms timers) and
            // AbstractKickoffItemDelegate.qml (the check on movedWithKeyboard in
            // onEntered).
            //
            // Deliberately no "did the pointer move?" heuristic: the scene position is
            // relative to the window and also changes when the layout moves under a
            // stationary pointer, which made such a test fire without any movement
            // (measured: a hover event arrived and was accepted while the mouse was
            // still). Only real signals are used here: key presses, content movement,
            // and the hover events Qt sends to the rows.
            property bool movedWithKeyboard: false
            property bool movedWithWheel: false
            // True while the result set is still being built and laid out: Qt sends
            // hover events to the rows that appear under the pointer at that moment.
            property bool resultsSettling: false
            // True once the pointer really moved since the last keyboard input.
            property bool pointerActive: false

            readonly property bool hoverBlocked: !pointerActive || movedWithKeyboard || movedWithWheel || resultsSettling

            // Scene position of the pointer: constant when only the content moves.
            // Source: the hoverEnabled handling of abstractkickoffitemdelegate, but the
            // comparison is measured (see notePointerMoved). The first event of a popup
            // session only seeds the position, and the seed is dropped when the popup
            // opens or closes - the popup is a different window than the panel button,
            // so its coordinates cannot be compared with the previous session's.
            HoverHandler {
                id: hoverHandler

                property bool seeded: false
                property point lastScenePosition

                onPointChanged: {
                    const position = point.scenePosition;

                    if (!hoverHandler.seeded) {
                        hoverHandler.seeded = true;
                        hoverHandler.lastScenePosition = position;
                        return;
                    }

                    if (Math.abs(position.x - hoverHandler.lastScenePosition.x) > 0.5 || Math.abs(position.y - hoverHandler.lastScenePosition.y) > 0.5) {
                        hoverHandler.lastScenePosition = position;
                        root.notePointerMoved();
                    }
                }
            }

            Connections {
                target: root.plasmoid

                function onExpandedChanged() {
                    hoverHandler.seeded = false;
                    resultsView.pointerActive = false;
                }
            }

            // A finished query is the moment the final rows are laid out: keep hover
            // out of the way a little longer (see hoverSelect).
            Connections {
                target: root.runnerModel

                function onQueryFinished() {
                    resultsView.resultsSettling = true;
                    resultsSettledTimer.restart();
                }
            }

            // Source: Kirigami.WheelHandler in KickoffListView.qml, which sets
            // movedWithWheel when the user scrolls. The list lives in a ScrollView
            // here, so the wheel belongs to the ScrollView: any content movement is
            // used as the trigger instead, which also covers programmatic scrolling.
            onContentYChanged: {
                resultsView.movedWithWheel = true;
                movedWithWheelTimer.restart();
            }

            // A pending Return is launched as soon as the query finishes (deferred
            // so that the bindings/results are updated first).
            Connections {
                target: root.runnerModel
                enabled: launchMatchTimer.running

                function onQueryFinished() {
                    launchMatchTimer.stop();
                    Qt.callLater(launchMatchTimer.triggered);
                }
            }

            Timer {
                id: launchMatchTimer

                interval: 750
                onTriggered: root.activateCurrent()
            }

            // As soon as the best match really matches the query, the queued Return
            // can be honoured (no need to wait for the whole query to finish).
            onCurrentItemChanged: {
                if (launchMatchTimer.running && root.currentItemMatchesQuery()) {
                    launchMatchTimer.stop();
                    launchMatchTimer.triggered();
                }
            }

            onCountChanged: {
                if (count === 0) {
                    currentIndex = -1;
                } else if (currentIndex < 0 || currentIndex >= count) {
                    currentIndex = 0;
                }

                // A new result set starts on the first result, with no hover: the row
                // the pointer rested on in the previous set must not keep the
                // highlight.
                hoveredIndex = -1;

                // And the rows that appear now must not take it either.
                resultsView.resultsSettling = true;
                resultsSettledTimer.restart();
            }

            delegate: Item {
                id: resultDelegate

                readonly property int itemIndex: index
                readonly property var itemModel: model
                readonly property string displayName: resultDelegate.itemModel?.display ?? ""
                readonly property string description: resultDelegate.itemModel?.description ?? ""
                // An application result is recognized by its favorite id (Kicker fills it
            // for entries that can be added to the favorites): the setting only
            // applies to those. Every other result (files, calculator, places...)
            // keeps its description, which is what makes it identifiable.
            // Source of the rule: applets/kickoff/contents/ui/KickoffListDelegate.qml,
            // where the description of a search result is shown unless it is an
            // application result.
            readonly property bool isApplicationResult: (resultDelegate.itemModel?.favoriteId ?? "") !== ""
            readonly property bool descriptionVisible: resultDelegate.description.length > 0
                && (root.showDescriptions || !resultDelegate.isApplicationResult)
                && resultDelegate.description !== resultDelegate.displayName
                // The result the Return key would launch (see activeIndex).
                readonly property bool selected: root.activeIndex === resultDelegate.itemIndex
                // Held down with the left button, as in the applications list.
                readonly property bool down: mouseArea.containsMouse && (mouseArea.pressedButtons & Qt.LeftButton)
                // Whether the description is elided (the row then shows it as a tooltip).
                readonly property alias descriptionTruncated: row.descriptionTruncated
                readonly property alias descriptionTooltipRequested: row.descriptionTooltipRequested

                width: resultsView.width
                implicitHeight: Math.max(Kirigami.Units.gridUnit * 2, row.implicitHeight + Kirigami.Units.smallSpacing * 3)

                function activate() {
                    if (resultsView.model && resultsView.model.trigger(resultDelegate.itemIndex, "", null)) {
                        root.closeLauncher();
                    }
                }

                function openActionMenu(x, y) {
                    if (!root.actionMenu) {
                        return;
                    }

                    root.actionMenu.openFor(resultDelegate, resultsView.model, resultDelegate.itemIndex, resultDelegate.itemModel?.actionList ?? null, root.favoritesModel, resultDelegate.itemModel?.favoriteId ?? null, x, y);
                }

                // Same tooltip rule as the applications list (see ApplicationRow).
                PlasmaComponents.ToolTip.text: row.descriptionTooltipRequested ? row.description : ""
                PlasmaComponents.ToolTip.visible: row.descriptionTooltipRequested
                PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay

                ApplicationRow {
                    id: row

                    anchors.fill: parent
                    displayName: resultDelegate.displayName
                    description: resultDelegate.description
                    descriptionVisible: resultDelegate.descriptionVisible
                    iconSize: root.rowIconSize
                    hovered: mouseArea.containsMouse
                    pressed: resultDelegate.down
                    decoration: resultDelegate.itemModel?.decoration ?? ""
                }

                // The applications list's highlight, on the result the Return key
                // would launch. It does not require the list to have the focus: while
                // the user types the focus is in the search field, but what is going
                // to be opened must still be visible. activeIndex follows the mouse
                // when it is over the list, so hover and selection never disagree.
                ListHighlight {
                    anchors.fill: parent
                    lit: resultDelegate.selected
                    pressed: resultDelegate.down
                }

                MouseArea {
                    id: mouseArea

                    anchors.fill: parent
                    // Hover stays enabled: Qt only sends these events when the pointer
                    // really moves over a row. The short block raised by key presses and
                    // by scrolling is applied in hoverSelect()/hoverLeave(), and it never
                    // re-triggers a hover event by itself.
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton

                    // Hovering selects (so the highlight stays on the last hovered
                    // result), but only while the pointer is in charge: a row appearing
                    // or moving under a stationary pointer emits these signals too.
                    onEntered: root.hoverSelect(resultDelegate.itemIndex)
                    onExited: root.hoverLeave()
                    onPositionChanged: root.hoverSelect(resultDelegate.itemIndex)
                    onPressed: (mouse) => {
                        if (mouse.button === Qt.RightButton) {
                            resultDelegate.openActionMenu(mouse.x, mouse.y);
                        }
                    }
                    onClicked: (mouse) => {
                        if (mouse.button !== Qt.LeftButton) {
                            return;
                        }

                        resultDelegate.activate();
                    }
                }
            }

            section {
                property: "group"
                criteria: ViewSection.FullString
                delegate: Item {
                    width: resultsView.width
                    height: Kirigami.Units.gridUnit * 2

                    PlasmaComponents.Label {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Kirigami.Units.smallSpacing
                        anchors.left: parent.left
                        anchors.leftMargin: Kirigami.Units.gridUnit
                        text: section
                    }
                }
            }

            // Keyboard navigation: the mouse hover is forgotten (and blocked until
            // the pointer moves) so that the highlight follows the keyboard, and the
            // selected result is scrolled into view.
            Keys.onUpPressed: (event) => {
                root.noteKeyboardInput();
                resultsView.hoveredIndex = -1;

                if (resultsView.currentIndex > 0) {
                    resultsView.decrementCurrentIndex();
                    resultsView.positionViewAtIndex(resultsView.currentIndex, ListView.Contain);
                } else {
                    root.searchFieldFocusRequested();
                }
                event.accepted = true;
            }
            Keys.onDownPressed: (event) => {
                root.noteKeyboardInput();
                resultsView.hoveredIndex = -1;

                if (resultsView.currentIndex < resultsView.count - 1) {
                    resultsView.incrementCurrentIndex();
                    resultsView.positionViewAtIndex(resultsView.currentIndex, ListView.Contain);
                }
                event.accepted = true;
            }
            Keys.onReturnPressed: (event) => {
                root.activateOnReturn();
                event.accepted = true;
            }
            Keys.onEnterPressed: (event) => {
                root.activateOnReturn();
                event.accepted = true;
            }
            // Escape is intentionally not handled here: when the user is searching
            // the event is forwarded from the search field, which owns Escape
            // (clear the query, then leave search mode).
        }

    }

    PlasmaExtras.PlaceholderMessage {
        anchors.centerIn: parent
        width: parent.width - Kirigami.Units.gridUnit * 4
        visible: resultsView.count === 0 && !(root.runnerModel && root.runnerModel.querying)
        iconName: "edit-none"
        text: root.tr("No matches")
    }
}
