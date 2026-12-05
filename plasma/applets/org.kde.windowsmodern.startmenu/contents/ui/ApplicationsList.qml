/*
    SPDX-FileCopyrightText: 2024 Karim

    SPDX-License-Identifier: GPL-2.0-or-later

    The "recent additions" section uses Kicker's newly-installed tracking
    (highlightNewlyInstalledApps in main.qml).
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kitemmodels as KItemModels
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.private.kicker as Kicker

/**
 * All installed applications, as a "recent additions" section (the
 * applications Kicker flags as newly installed) followed by the scrollable
 * first-letter list.
 *
 * Right clicking an entry opens the Kicker action menu, dragging an entry
 * allows dropping it on the favorites grid.
 */
Item {
    id: root

    // Kicker.AppsModel exposing the flattened application list.
    property var applicationsModel: null
    // Kicker favorites model, used by the "Add to Favorites" action.
    property var favoritesModel: null
    // Shared AppActionMenu instance (owned by main.qml).
    property var actionMenu: null
    // Shared drag source item (owned by main.qml).
    property var dragSource: null
    // The PlasmoidItem, used to close the popup once an app was launched.
    property var plasmoid: null
    property bool dragEnabled: false
    // Whether the description of an application is shown under its name (off by
    // default, see contents/config/main.xml).
    property bool showDescriptions: false
    // Size of the row icons (the applicationIconSize setting).
    property int rowIconSize: Kirigami.Units.iconSizes.smallMedium
    // Whether the "recent additions" header is shown at all.
    property bool showRecentAdditions: true

    // The underlying ListView (used for tests/inspection, like the other lists).
    readonly property alias view: listView

    readonly property real preferredWidth: Kirigami.Units.gridUnit * 18

    /**
     * Applications Kicker considers newly installed, as plain objects holding
     * everything a row needs (including the row they come from).
     *
     * A proxy model cannot be used here: it would hide Kicker's trigger() and
     * its action list, so the rows would neither launch nor offer the Kicker
     * actions. Collecting the roles keeps the source model as the target.
     */
    property var recentApplications: []
    readonly property int recentlyAddedCount: recentApplications.length

    // i18n() is provided by the Plasma QML environment; fall back to the
    // untranslated string so that the component can also be instantiated
    // outside of plasmashell (tests).
    function tr(message) {
        return typeof i18n === "function" ? i18n(message) : message;
    }

    // KRoleNames is an attached property: it can only be reached through a
    // statically typed model. This empty one is only used to translate role
    // names into role numbers.
    readonly property Kicker.AppsModel roleResolver: Kicker.AppsModel {
        autoPopulate: false
    }

    function role(name) {
        return roleResolver.KItemModels.KRoleNames.role(name);
    }

    function refreshRecentApplications() {
        const model = root.applicationsModel;
        const applications = [];

        if (model) {
            const isNewRole = root.role("isNewlyInstalled");
            const descriptionRole = root.role("description");
            const urlRole = root.role("url");
            const favoriteIdRole = root.role("favoriteId");

            for (let row = 0; row < model.count; ++row) {
                const index = model.index(row, 0);

                if (model.data(index, isNewRole) !== true) {
                    continue;
                }

                // The action list is deliberately not read here: building it is
                // costly and needs the applet interface, so it is only fetched
                // when the action menu is actually opened (see
                // actionListForRow()).
                applications.push({
                    row,
                    display: model.data(index, Qt.DisplayRole),
                    // The description is a plain role (unlike the action list), so it
                    // can be collected here: the recent rows honour the "show
                    // descriptions" setting like the rest of the list.
                    description: model.data(index, descriptionRole) ?? "",
                    decoration: model.data(index, Qt.DecorationRole),
                    url: model.data(index, urlRole),
                    favoriteId: model.data(index, favoriteIdRole)
                });
            }
        }

        root.recentApplications = applications;
    }

    /** Kicker actions of a row of the applications model, on demand. */
    function actionListForRow(row) {
        const model = root.applicationsModel;

        if (!model || row < 0 || row >= model.count) {
            return null;
        }

        return model.data(model.index(row, 0), root.role("actionList")) ?? null;
    }

    onApplicationsModelChanged: refreshRecentApplications()

    Component.onCompleted: refreshRecentApplications()

    // The applications model is rebuilt (reset) on every refresh.
    Connections {
        target: root.applicationsModel

        function onModelReset() {
            root.refreshRecentApplications();
        }
    }

    // The recent additions are the header of the list (see below): they are part of
    // the scrolling content, so they scroll away with the rest of the applications
    // instead of being pinned at the top.
    PlasmaComponents.ScrollView {
        id: scrollView

        anchors.fill: parent

        ListView {
            id: listView

            anchors.fill: parent
            // The ScrollView already reserves the width of its scroll bar in
            // rightPadding (and it is 0 when there is nothing to scroll).
            anchors.rightMargin: scrollView.rightPadding + Kirigami.Units.largeSpacing
            // Qt's default (DragAndOvershootBounds) lets a trackpad fling leave the
            // list past its end, with the last row stuck at the top. The two other
            // lists already set this; this one was the only one relying on the default.
            boundsBehavior: Flickable.StopAtBounds
            spacing: Kirigami.Units.smallSpacing
            // Room after the last application: the list reaches the window's
            // bottom edge, against the taskbar.
            bottomMargin: Kirigami.Units.largeSpacing
            model: root.applicationsModel
            focus: true

            // The recent additions are the header of the list: they are part of the
            // scrolling content, so they scroll away with the rest of the
            // applications instead of being pinned at the top.
            header: Column {
                id: recentSection

                width: listView.width
                visible: root.showRecentAdditions && root.recentlyAddedCount > 0
                // An invisible header would still reserve its height.
                height: visible ? implicitHeight : 0

                Item {
                    width: parent.width
                    height: Kirigami.Units.gridUnit * 2

                    PlasmaComponents.Label {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Kirigami.Units.smallSpacing
                        anchors.left: parent.left
                        anchors.leftMargin: Kirigami.Units.gridUnit
                        text: root.tr("Recent additions")
                    }
                }

                Repeater {
                    model: root.recentApplications

                    delegate: ApplicationListDelegate {
                        itemModel: modelData
                        targetModel: root.applicationsModel
                        targetIndex: modelData.row
                        actionListProvider: root.actionListForRow
                        rowWidth: recentSection.width
                        descriptionVisible: root.showDescriptions
                        rowIconSize: root.rowIconSize

                        actionMenu: root.actionMenu
                        favoritesModel: root.favoritesModel
                        dragSource: root.dragSource
                        plasmoid: root.plasmoid
                        dragEnabled: root.dragEnabled
                    }
                }
            }

            delegate: ApplicationListDelegate {
                actionMenu: root.actionMenu
                favoritesModel: root.favoritesModel
                dragSource: root.dragSource
                plasmoid: root.plasmoid
                dragEnabled: root.dragEnabled
                descriptionVisible: root.showDescriptions
                rowIconSize: root.rowIconSize
            }

            highlightFollowsCurrentItem: false

            // Group by first letter (only this model is sorted that way).
            section {
                property: model && model.description === "KICKER_ALL_MODEL" ? "group" : "_unset"
                criteria: ViewSection.FirstCharacter
                delegate: Item {
                    height: Kirigami.Units.gridUnit * 2

                    PlasmaComponents.Label {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Kirigami.Units.smallSpacing
                        anchors.left: parent.left
                        anchors.leftMargin: Kirigami.Units.gridUnit
                        text: section.length === 1 ? section.toUpperCase() : section
                    }
                }
            }

            Connections {
                target: root.plasmoid

                function onExpandedChanged() {
                    if (!root.plasmoid.expanded) {
                        listView.positionViewAtBeginning();
                    }
                }
            }
        }
    }
}
