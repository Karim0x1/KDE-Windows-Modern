/*
    SPDX-FileCopyrightText: 2024 Karim

    SPDX-License-Identifier: GPL-2.0-or-later

    Actions, search and drag & drop are based on KDE's Kickoff/Kicker applets
    (SPDX-FileCopyrightText: 2011-2024 the Kickoff and Kicker authors,
    SPDX-License-Identifier: GPL-2.0-or-later).
*/

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid
import org.kde.plasma.private.kicker as Kicker

import "win10"

PlasmoidItem {
    id: root

    // The Start logo (the "icon" config entry, as in Kickoff; the global
    // theme's layout sets it): Windows Modern's icon theme draws Windows 10's.
    Plasmoid.icon: root.configValue("icon", "start-here")
    preferredRepresentation: compactRepresentation
    // Windows 10's Start button fills the taskbar's thickness, with no
    // panel margin around it (its lit background reaches the edges).
    Plasmoid.constraintHints: Plasmoid.CanFillArea
    compactRepresentation: CompactRepresentation {
        launcher: root
    }

    // ---------------------------------------------------------------------
    // Metrics (everything scales with the theme's font metrics / icon sizes)
    // ---------------------------------------------------------------------
    readonly property int contentSpacing: Kirigami.Units.smallSpacing
    // Windows 10's Start menu is 640 px tall, its rail 48 px wide.
    readonly property int contentHeight: 640
    readonly property int sideBarWidth: 48

    // ---------------------------------------------------------------------
    // Configuration (package/contents/config/main.xml)
    //
    // Read defensively: the applet can also be instantiated outside plasmashell
    // (tests), where Plasmoid.configuration does not exist.
    // ---------------------------------------------------------------------
    function configValue(key, fallback) {
        const configuration = Plasmoid.configuration;
        return configuration !== undefined && configuration !== null && configuration[key] !== undefined ? configuration[key] : fallback;
    }

    readonly property bool showListDescriptions: root.configValue("showListDescriptions", false)
    readonly property bool showResultDescriptions: root.configValue("showResultDescriptions", false)
    readonly property bool showRecentAdditions: root.configValue("showRecentAdditions", true)
    readonly property bool userButtonVisible: root.configValue("showUserButton", true)
    readonly property bool downloadsButtonVisible: root.configValue("showDownloadsButton", true)
    readonly property bool homeButtonVisible: root.configValue("showHomeButton", true)
    readonly property bool documentsButtonVisible: root.configValue("showDocumentsButton", false)
    readonly property bool musicButtonVisible: root.configValue("showMusicButton", false)
    readonly property bool picturesButtonVisible: root.configValue("showPicturesButton", false)
    readonly property bool videosButtonVisible: root.configValue("showVideosButton", false)
    readonly property bool networkButtonVisible: root.configValue("showNetworkButton", false)
    readonly property bool settingsButtonVisible: root.configValue("showSettingsButton", true)
    // Room taken by the favorites column is computed inline in the Layout bindings
    // below (see the comment there): the ids of the layout are only in scope in those
    // expressions, not in a function or a property declared on the root.
    // 0 = small (the size the grid always had), 1 = medium, 2 = large.
    // Size of the row icons in the applications list and the search results.
    readonly property int applicationIconSizeIndex: Math.max(0, Math.min(1, root.configValue("applicationIconSize", 0)))
    readonly property int applicationIconSize: [Kirigami.Units.iconSizes.smallMedium, Kirigami.Units.iconSizes.medium][root.applicationIconSizeIndex]
    readonly property int favoriteIconSizeIndex: Math.max(0, Math.min(2, root.configValue("favoriteIconSize", 0)))
    // Windows 10's small, medium and large tiles (48, 100 and 204 px) and the
    // 4 px gap after each.
    readonly property int favoriteCellSize: [52, 104, 208][root.favoriteIconSizeIndex]

    // Dragging applications/favorites around is only allowed on a mutable
    // containment, like in Kickoff.
    readonly property bool mutable: Plasmoid.immutability !== PlasmaCore.Types.SystemImmutable

    // ---------------------------------------------------------------------
    // Search state
    // ---------------------------------------------------------------------
    // Set by the search field itself (see fullRepresentation).
    // Typed as var on purpose: declaring it as Item makes qmllint complain
    // about the TextField members (text/clear) it is used with.
    property var searchField: null

    SearchState {
        id: search

        searchField: root.searchField
    }

    // Whether there is a query. Search results replace the lists only then.
    readonly property bool searching: search.hasQuery
    // Whether the search bar must be shown (search mode, or a pending query).
    readonly property bool searchBarVisible: search.barVisible

    function startSearch(initialText) {
        search.start(initialText);
    }

    function clearSearch() {
        search.clear();

        // Give the focus back to the launcher.
        if (root.fullRepresentationItem !== null) {
            root.fullRepresentationItem.forceActiveFocus(Qt.OtherFocusReason);
        }
    }

    // ---------------------------------------------------------------------
    // Models
    // ---------------------------------------------------------------------
    readonly property Kicker.RootModel rootModel: Kicker.RootModel {
        flat: true // have categories, but no subcategories
        appletInterface: root
        appNameFormat: 0
        sorted: true
        showSeparators: false // the list is sorted, so no separators are needed
        showTopLevelItems: true
        showAllApps: true
        showAllAppsCategorized: false
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        showFavoritesPlaceholder: true
        highlightNewlyInstalledApps: true

        Component.onCompleted: {
            favoritesModel.initForClient("org.kde.windowsmodern.startmenu.favorites.instance-" + Plasmoid.id);
        }
    }

    readonly property var favoritesModel: root.rootModel.favoritesModel

    // "All Applications" child model of the root model. It is looked up by
    // description instead of by row number, because the root model also
    // contains the favorites placeholder and is rebuilt on every refresh.
    property var applicationsModel: null

    function refreshApplicationsModel() {
        let model = null;

        for (let i = 0; i < root.rootModel.count; ++i) {
            const candidate = root.rootModel.modelForRow(i);

            if (candidate && candidate.description === "KICKER_ALL_MODEL") {
                model = candidate;
                break;
            }
        }

        root.applicationsModel = model;
    }

    Connections {
        target: root.rootModel

        function onModelReset() {
            root.refreshApplicationsModel();
        }
    }

    readonly property Kicker.RunnerModel runnerModel: Kicker.RunnerModel {
        query: root.searchField ? root.searchField.text : ""
        appletInterface: root
        mergeResults: true
        favoritesModel: root.favoritesModel

        onRequestUpdateQuery: (query) => {
            if (root.searchField) {
                root.searchField.text = query;
            }
        }
    }

    Component.onCompleted: {
        root.refreshApplicationsModel();
    }

    onExpandedChanged: {
        if (!root.expanded) {
            root.clearSearch();
        }
    }

    fullRepresentation: Item {
        id: fullRepresentationItem

        // The favorites column takes no room at all when it is hidden (no empty zone
        // on the right). Inline on purpose: an id declared in the layout is not in
        // scope inside a function or a property of this item.
        // The favorites column is counted whenever it *exists* (a favorite is set),
        // not while it is displayed: otherwise the launcher's own size would change
        // when a search starts, and the shell re-applies the applet's implicit size
        // when it changes - which threw away a manual resize (and squeezed the
        // favorites grid back).
        Layout.minimumWidth: root.sideBarWidth + applicationsList.preferredWidth + (root.favoritesModel !== null && root.favoritesModel.count > 0 ? root.contentSpacing + favoritesList.minimumColumnWidth : 0)
        Layout.preferredWidth: root.sideBarWidth + applicationsList.preferredWidth + (root.favoritesModel !== null && root.favoritesModel.count > 0 ? root.contentSpacing + favoritesList.preferredColumnWidth : 0)
        Layout.minimumHeight: Kirigami.Units.gridUnit * 18
        // Constant, search bar included or not: the bar takes its room inside
        // this height (it shrinks the lists), so that the launcher size never
        // changes while searching. A size change makes the shell re-apply the
        // applet's implicit size, which would throw away a manual resize (and
        // therefore squeeze the favorites grid).
        Layout.preferredHeight: root.contentHeight

        // The container sizes the popup from these: set them explicitly so
        // that it does not depend on the Layout attached properties alone.
        implicitWidth: Layout.preferredWidth
        implicitHeight: Layout.preferredHeight

        anchors.fill: parent

        // ── Windows 10's surface ────────────────────────────────────────
        // Plasma puts the launcher in an applet popup. Windows 10's Start is
        // flat and square (#1F1F1F dark, #E4E4E4 light), with no frame against
        // the taskbar or the screen's edges: the theme's frame is hidden and the
        // theme's "start-menu" surface fills the whole window instead. It follows
        // the panel's opacity, as every popup of a panel applet does.
        readonly property var popup: Window.window && ("removeBorderStrategy" in Window.window) ? Window.window : null
        readonly property var popupContent: popup ? popup.mainItem : null
        readonly property bool opaque: (Plasmoid.containmentDisplayHints & PlasmaCore.Types.ContainmentPrefersOpaqueBackground) !== 0
        readonly property string surfacesPath: opaque ? "solid/widgets/windowsmodern-surfaces"
                                                      : "widgets/windowsmodern-surfaces"

        Binding {
            target: fullRepresentationItem.popup
            when: fullRepresentationItem.popup !== null
            property: "removeBorderStrategy"
            value: 0x1 | 0x2 // AtScreenEdges | AtPanelEdges
        }

        // The theme's solid frame: its mask (what KWin blurs behind the window)
        // is square, as the menu is.
        Binding {
            target: fullRepresentationItem.popup
            when: fullRepresentationItem.popup !== null
            property: "backgroundHints"
            value: 1 // PlasmaWindow.SolidBackground
        }

        readonly property Item themeFrame: {
            if (!popup) {
                return null;
            }
            for (const child of popup.contentItem.children) {
                if (String(child).startsWith("PlasmaQuick::DialogBackground")) {
                    return child;
                }
            }
            return null;
        }
        Binding {
            target: fullRepresentationItem.themeFrame
            when: target !== null
            property: "visible"
            value: false
        }

        // Plasma's line against the panel.
        readonly property Item panelLine: {
            if (!popupContent) {
                return null;
            }
            for (const child of popupContent.children) {
                if (String(child).startsWith("KSvg::SvgItem")) {
                    return child;
                }
            }
            return null;
        }
        Binding {
            target: fullRepresentationItem.panelLine
            when: target !== null
            property: "visible"
            value: false
        }

        Style {
            id: w10Colors
        }

        // How far this item sits from the window's edges: the popup's
        // paddings and the gap Plasma keeps for its line against the panel.
        // The layout below reaches over them, so the rail is flush with the
        // window's edges, as Windows 10's is.
        property rect inset: Qt.rect(0, 0, 0, 0)
        function updateInset() {
            if (!popup || !popup.contentItem) {
                inset = Qt.rect(0, 0, 0, 0);
                return;
            }
            const p = fullRepresentationItem.mapToItem(popup.contentItem, 0, 0);
            inset = Qt.rect(Math.max(0, p.x), Math.max(0, p.y),
                            Math.max(0, popup.contentItem.width - p.x - fullRepresentationItem.width),
                            Math.max(0, popup.contentItem.height - p.y - fullRepresentationItem.height));
        }
        onWidthChanged: Qt.callLater(updateInset)
        onHeightChanged: Qt.callLater(updateInset)
        onPopupChanged: Qt.callLater(updateInset)
        Connections {
            target: fullRepresentationItem.popup
            ignoreUnknownSignals: true

            function onWidthChanged() {
                Qt.callLater(fullRepresentationItem.updateInset);
            }
            function onHeightChanged() {
                Qt.callLater(fullRepresentationItem.updateInset);
            }
            function onVisibleChanged() {
                Qt.callLater(fullRepresentationItem.updateInset);
            }
            function onBordersChanged() {
                Qt.callLater(fullRepresentationItem.updateInset);
            }
        }

        Surface {
            parent: fullRepresentationItem.popup ? fullRepresentationItem.popup.contentItem : fullRepresentationItem
            anchors.fill: parent
            z: -1
            imagePath: fullRepresentationItem.surfacesPath
            elementId: "start-menu"
            fallback: w10Colors.menu
        }

        // The rail and its power menu close with the launcher.
        Connections {
            target: root

            function onExpandedChanged() {
                if (!root.expanded) {
                    sideBar.reset();
                }
            }
        }

        // Shared drag source, used for application -> favorites drag & drop.
        Item {
            id: dragSource

            property Item sourceItem: null

            Drag.active: false
            Drag.dragType: Drag.Automatic
            Drag.supportedActions: Qt.CopyAction | Qt.LinkAction | Qt.MoveAction
            Drag.imageSource: ""
        }

        // Shared right click menu.
        AppActionMenu {
            id: actionMenu
            plasmoid: root
        }

        // Typing anywhere in the launcher starts a search; Ctrl+F focuses the
        // search field.
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_F && event.modifiers === Qt.ControlModifier) {
                root.startSearch(root.searching ? root.searchField.text : "");
                event.accepted = true;
                return;
            }

            // Ctrl+V: paste the clipboard into the search field, opening the search
            // if needed. When the field already has the focus it handles the key
            // itself and this handler is not reached.
            if (event.key === Qt.Key_V && event.modifiers === Qt.ControlModifier) {
                search.paste();
                event.accepted = true;
                return;
            }

            if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) {
                return;
            }

            const text = event.text;

            if (text.length === 1 && text.charCodeAt(0) >= 0x20) {
                if (search.active && root.searchField !== null) {
                    // The search bar is already up but does not have the focus
                    // (yet): append the character instead of replacing the
                    // query. When the field has the focus it handles the key
                    // itself and this handler is not reached at all.
                    root.searchField.text += text;
                    root.searchField.forceActiveFocus(Qt.ShortcutFocusReason);
                } else {
                    root.startSearch(text);
                }

                event.accepted = true;
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: -fullRepresentationItem.inset.x
            anchors.topMargin: -fullRepresentationItem.inset.y
            anchors.rightMargin: -fullRepresentationItem.inset.width
            anchors.bottomMargin: -fullRepresentationItem.inset.height
            spacing: 0

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: root.contentSpacing

                // The rail keeps its full height, so its buttons stay aligned at
                // the bottom left; it opens over the lists (z).
                SideBar {
                    id: sideBar

                    z: 10
                    Layout.fillHeight: true
                    userButtonVisible: root.userButtonVisible
                    downloadsButtonVisible: root.downloadsButtonVisible
                    homeButtonVisible: root.homeButtonVisible
                    documentsButtonVisible: root.documentsButtonVisible
                    musicButtonVisible: root.musicButtonVisible
                    picturesButtonVisible: root.picturesButtonVisible
                    videosButtonVisible: root.videosButtonVisible
                    networkButtonVisible: root.networkButtonVisible
                    settingsButtonVisible: root.settingsButtonVisible
                    Layout.preferredWidth: root.sideBarWidth
                    Layout.minimumWidth: root.sideBarWidth
                    Layout.maximumWidth: root.sideBarWidth
                }

                // Everything right of the rail: the lists and, below them, the
                // search bar. The lists are laid out in their own column so the
                // bar can never be pushed out of the visible area.
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 0

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: root.contentSpacing

                        ApplicationsList {
                            id: applicationsList

                            Layout.fillHeight: true
                            Layout.preferredWidth: applicationsList.preferredWidth
                            // Without the favorites column, the applications list takes the
                            // whole width instead of leaving an empty zone.
                            Layout.fillWidth: !favoritesList.shown
                            visible: !root.searching

                            applicationsModel: root.applicationsModel
                            favoritesModel: root.favoritesModel
                            actionMenu: actionMenu
                            dragSource: dragSource
                            plasmoid: root
                            dragEnabled: root.mutable
                            rowIconSize: root.applicationIconSize
                            showDescriptions: root.showListDescriptions
                            showRecentAdditions: root.showRecentAdditions
                        }

                        SearchResultsList {
                            id: searchResultsView

                            // Same total width as the normal view (applications
                            // + favorites), so that switching to the results
                            // never changes the launcher width - which would
                            // otherwise squeeze the favorites grid.
                            // Same condition as the launcher's own width (see above): the
                            // results take the full width the favorites column occupies in
                            // the normal view, even though that column is hidden while
                            // searching.
                            Layout.preferredWidth: applicationsList.preferredWidth + (root.favoritesModel !== null && root.favoritesModel.count > 0 ? favoritesList.preferredColumnWidth + root.contentSpacing : 0)
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            visible: root.searching

                            runnerModel: root.runnerModel
                            favoritesModel: root.favoritesModel
                            actionMenu: actionMenu
                            plasmoid: root
                            rowIconSize: root.applicationIconSize
                            showDescriptions: root.showResultDescriptions

                            onSearchFieldFocusRequested: searchField.forceActiveFocus(Qt.BacktabFocusReason)
                        }

                        // Only shown when there is at least one favorite, like
                        // before. Dropping an application on the grid therefore
                        // requires at least one favorite to already exist.
                        FavoriteList {
                            id: favoritesList

                            // Whether the favorites column takes part in the
                            // layout. It is hidden by giving it no size rather
                            // than by toggling `visible`: an item that leaves and
                            // re-enters a layout can keep a stale geometry, which
                            // used to reset the grid after a search.
                            readonly property bool shown: !root.searching && root.favoritesModel !== null && root.favoritesModel.count > 0

                            // Hidden both ways on purpose: a zero width is not enough,
                            // because the ScrollView reparents its GridView into its own
                            // content item, which can then draw outside the (empty)
                            // column - the grid appeared even with no favourite at all.
                            visible: favoritesList.shown
                            Layout.fillWidth: favoritesList.shown
                            Layout.fillHeight: true
                            Layout.preferredWidth: favoritesList.shown ? favoritesList.preferredColumnWidth : 0
                            Layout.minimumWidth: favoritesList.shown ? favoritesList.minimumColumnWidth : 0
                            Layout.maximumWidth: favoritesList.shown ? Number.POSITIVE_INFINITY : 0

                            favoritesModel: root.favoritesModel
                            actionMenu: actionMenu
                            dragSource: dragSource
                            plasmoid: root
                            dragEnabled: root.mutable
                            cellSize: root.favoriteCellSize
                        }
                    }

                    // Only visible while searching, and only as wide as the
                    // content (the rail's buttons stay where they are).
                    PlasmaExtras.SearchField {
                        id: searchField

                        Layout.fillWidth: true
                        Layout.margins: root.contentSpacing
                        visible: root.searchBarVisible

                        Binding {
                            target: root
                            property: "searchField"
                            value: searchField
                            restoreMode: Binding.RestoreNone
                        }

                        // Keeps the search state in sync when the query
                        // changes without going through startSearch().
                        onTextChanged: {
                            search.noteQueryChanged();
                            // Typing takes the selection away from the pointer (a
                            // result created under a stationary pointer would
                            // otherwise be the one Return opens) and starts the new
                            // query from its best match.
                            searchResultsView.noteQueryChanged();
                        }

                        onAccepted: {
                            // The clear button (and Return on an empty query)
                            // also emits accepted(): hide the bar again.
                            if (searchField.text.length === 0) {
                                root.clearSearch();
                                return;
                            }

                            // Queued if the results are not meaningful yet (see
                            // SearchResultsList.activateOnReturn()).
                            searchResultsView.activateOnReturn();
                        }

                        // The focus stays in the search field while the user
                        // types: unhandled keys (up/down) are forwarded to the
                        // results list so that the selection can be moved with
                        // the keyboard without leaving the field. Keys the
                        // field handles itself (text, Return) are handled first.
                        Keys.priority: Keys.AfterItem
                        Keys.forwardTo: root.searching ? [searchResultsView.view] : []

                        Keys.onEscapePressed: (event) => {
                            if (searchField.text.length > 0) {
                                searchField.clear();
                            } else {
                                root.clearSearch();
                            }

                            event.accepted = true;
                        }
                    }
                }
            }
        }
    }
}
