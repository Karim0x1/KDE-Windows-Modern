/*
    SPDX-FileCopyrightText: 2024 Karim

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Layouts
import Qt.labs.platform as Labs
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.private.kicker as Kicker

/**
 * Narrow vertical rail of shortcuts, on the left hand side of the launcher.
 */
ColumnLayout {
    id: root

    spacing: Kirigami.Units.smallSpacing * 2

    // One toggle per shortcut (see contents/config/main.xml). The power button has
    // no toggle: it always stays.
    property bool userButtonVisible: true
    property bool downloadsButtonVisible: true
    property bool homeButtonVisible: true
    property bool settingsButtonVisible: true

    // The buttons, exposed for tests/inspection (like `view` in the list
    // components).
    readonly property alias userButtonItem: userButton
    readonly property alias downloadsButtonItem: downloadsButton
    readonly property alias homeButtonItem: homeButton
    readonly property alias settingsButtonItem: settingsButton
    readonly property alias powerButtonItem: powerButton

    // i18n() is provided by the Plasma QML environment; fall back to the
    // untranslated string so that the component can also be instantiated
    // outside of plasmashell (tests).
    function tr(message) {
        return typeof i18n === "function" ? i18n(message) : message;
    }

    function openFolder(location) {
        if (location === undefined || location === null || location.length === 0) {
            return;
        }

        // Qt.labs.platform's StandardPaths already returns a file:// URL. Prefixing
        // it again produced file://file:///home/... whose host made KIO look for a
        // remote location (it tried an SMB share instead of the local folder).
        const value = String(location);

        Qt.openUrlExternally(value.startsWith("file:") ? value : "file://" + value.replace(/ /g, "%20"));
    }

    // System actions (suspend, reboot, shutdown) come from the same Kicker
    // model Kickoff uses, so that labels and availability match the session.
    Kicker.SystemModel {
        id: systemModel
    }

    // Maps a Kicker system action id ("suspend", "shutdown", "reboot") to the
    // row of the system model, so that the menu can trigger it.
    property var systemActionIndexes: ({})

    function noteSystemAction(id, index) {
        const map = Object.assign({}, root.systemActionIndexes);
        map[id] = index;
        root.systemActionIndexes = map;
    }

    Repeater {
        model: systemModel

        delegate: Item {
            property int actionIndex: index
            property var actionModel: model

            visible: false
            width: 0
            height: 0

            Component.onCompleted: root.noteSystemAction(actionModel.favoriteId, actionIndex)
        }
    }

    PlasmaComponents.ToolButton {
        id: userButton

        Layout.fillWidth: true
        visible: root.userButtonVisible
        // Freedesktop name for the Users settings (the button opens kcm_users):
        // present in Breeze, Breeze Dark and AdwaitaLegacy, unlike "user" or
        // "user-identity" (KDE themes only) and "avatar-default" (Adwaita only).
        icon.name: "system-users"
        text: root.tr("User Settings")
        display: PlasmaComponents.ToolButton.IconOnly

        PlasmaComponents.ToolTip.text: text
        PlasmaComponents.ToolTip.visible: hovered
        PlasmaComponents.ToolTip.delay: Application.styleHints.mousePressAndHoldInterval

        onClicked: KCM.KCMLauncher.openSystemSettings("kcm_users")
    }

    Item {
        Layout.fillHeight: true
    }

    PlasmaComponents.ToolButton {
        id: downloadsButton

        Layout.fillWidth: true
        visible: root.downloadsButtonVisible
        // The button opens the Downloads *folder*: "folder-download" is the standard
        // name for it and exists in every theme, "download" only in KDE themes.
        icon.name: "folder-download"
        text: root.tr("Downloads")
        display: PlasmaComponents.ToolButton.IconOnly

        PlasmaComponents.ToolTip.text: text
        PlasmaComponents.ToolTip.visible: hovered
        PlasmaComponents.ToolTip.delay: Application.styleHints.mousePressAndHoldInterval

        onClicked: root.openFolder(Labs.StandardPaths.writableLocation(Labs.StandardPaths.DownloadLocation))
    }

    PlasmaComponents.ToolButton {
        id: homeButton

        Layout.fillWidth: true
        visible: root.homeButtonVisible
        icon.name: "folder"
        text: root.tr("Home Folder")
        display: PlasmaComponents.ToolButton.IconOnly

        PlasmaComponents.ToolTip.text: text
        PlasmaComponents.ToolTip.visible: hovered
        PlasmaComponents.ToolTip.delay: Application.styleHints.mousePressAndHoldInterval

        onClicked: root.openFolder(Labs.StandardPaths.writableLocation(Labs.StandardPaths.HomeLocation))
    }

    PlasmaComponents.ToolButton {
        id: settingsButton

        Layout.fillWidth: true
        visible: root.settingsButtonVisible
        // Freedesktop standard name, present in every theme (Breeze, Adwaita...),
        // unlike "settings" (no theme at all) or "settings-configure" (KDE themes
        // only). Symbolic variants exist too, so Plasma picks the monochrome one
        // when the theme asks for it.
        icon.name: "preferences-system"
        text: root.tr("System Settings")
        display: PlasmaComponents.ToolButton.IconOnly

        PlasmaComponents.ToolTip.text: text
        PlasmaComponents.ToolTip.visible: hovered
        PlasmaComponents.ToolTip.delay: Application.styleHints.mousePressAndHoldInterval

        onClicked: KCM.KCMLauncher.openSystemSettings("")
    }

    PlasmaComponents.ToolButton {
        id: powerButton

        Layout.fillWidth: true
        icon.name: "system-shutdown"
        icon.width: Kirigami.Units.iconSizes.smallMedium
        icon.height: Kirigami.Units.iconSizes.smallMedium
        text: root.tr("Power / Session")
        display: PlasmaComponents.ToolButton.IconOnly

        PlasmaComponents.ToolTip.text: text
        PlasmaComponents.ToolTip.visible: hovered
        PlasmaComponents.ToolTip.delay: Application.styleHints.mousePressAndHoldInterval

        onClicked: {
            powerMenu.visualParent = powerButton;
            powerMenu.openRelative();
        }

        PlasmaExtras.Menu {
            id: powerMenu

            placement: PlasmaExtras.Menu.PopupPlacement.TopPosedLeftAlignedPopup

            PlasmaExtras.MenuItem {
                text: root.tr("Suspend")
                icon: "system-suspend"
                enabled: root.systemActionIndexes["suspend"] !== undefined
                onClicked: systemModel.trigger(root.systemActionIndexes["suspend"], "", null)
            }
            PlasmaExtras.MenuItem {
                text: root.tr("Shut Down")
                icon: "system-shutdown"
                enabled: root.systemActionIndexes["shutdown"] !== undefined
                onClicked: systemModel.trigger(root.systemActionIndexes["shutdown"], "", null)
            }
            PlasmaExtras.MenuItem {
                text: root.tr("Restart")
                icon: "system-reboot"
                enabled: root.systemActionIndexes["reboot"] !== undefined
                onClicked: systemModel.trigger(root.systemActionIndexes["reboot"], "", null)
            }
        }
    }
}
