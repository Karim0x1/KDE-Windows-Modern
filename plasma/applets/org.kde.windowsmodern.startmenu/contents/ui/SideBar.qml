/*
    SPDX-FileCopyrightText: 2024 Karim
    SPDX-FileCopyrightText: 2026 Windows Modern contributors

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Templates as T
import Qt.labs.platform as Labs
import Qt5Compat.GraphicalEffects
import org.kde.coreaddons as KCoreAddons
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.kicker as Kicker

import "win10"

/**
 * Narrow vertical rail of shortcuts, on the left hand side of the launcher.
 *
 * Windows 10's Start rail, measured in a Windows 10 VM at 100%: 48 px wide,
 * flat buttons 48 px tall with 16 px line glyphs centred 25 px from the left,
 * the menu button at the top and the shortcuts at the bottom in Windows
 * 10's order: the account, Documents, Downloads, Music, Pictures, Videos,
 * Network, the personal folder (Home), Settings, Power. Resting the pointer on it
 * (or clicking the menu button) opens it over the applications list: 256 px,
 * "START" in bold at the top, each button named in 15 px text 50 px from the
 * left, a shadow on the list.
 *
 * The account and Power each open a menu in the launcher's window, 4 px
 * above the button from the menu's left edge (the account's: "Change account
 * settings", "Lock", "Sign out"; Power's: Sleep, Shut down, Restart). Both
 * are Windows 10's rail menu: at least 258 px with a 1 px border
 * (#1C1C1C / #C5C5C5) on "start-popup" (#2B2B2B / #E4E4E4), 5 px above and
 * below the rows, 32 px rows, the glyph centred 22 px in, 12 px text 42 px
 * in, the hovered row lit (#404040 / #F4F4F4), lighter still while pressed
 * in dark mode, darker in light (#555555 / #EFEFEF), and shrunk to 97%.
 */
Item {
    id: root

    // One toggle per shortcut (see contents/config/main.xml). The power button has
    // no toggle: it always stays.
    property bool userButtonVisible: true
    property bool downloadsButtonVisible: true
    property bool homeButtonVisible: true
    property bool documentsButtonVisible: false
    property bool musicButtonVisible: false
    property bool picturesButtonVisible: false
    property bool videosButtonVisible: false
    property bool networkButtonVisible: false
    property bool settingsButtonVisible: true


    // The buttons, exposed for tests/inspection (like `view` in the list
    // components).
    readonly property alias userButtonItem: userButton
    readonly property alias downloadsButtonItem: downloadsButton
    readonly property alias homeButtonItem: homeButton
    readonly property alias documentsButtonItem: documentsButton
    readonly property alias musicButtonItem: musicButton
    readonly property alias picturesButtonItem: picturesButton
    readonly property alias videosButtonItem: videosButton
    readonly property alias networkButtonItem: networkButton
    readonly property alias settingsButtonItem: settingsButton
    readonly property alias powerButtonItem: powerButton
    readonly property alias userMenuItem: userMenu
    readonly property alias powerMenuItem: powerMenu

    readonly property int collapsedWidth: 48
    readonly property int expandedWidth: 256
    property bool expanded: false
    readonly property bool open: pane.width > root.collapsedWidth

    implicitWidth: root.collapsedWidth

    // i18n() is provided by the Plasma QML environment; fall back to the
    // untranslated string so that the component can also be instantiated
    // outside of plasmashell (tests).
    function tr(message) {
        return typeof i18n === "function" ? i18n(message) : message;
    }

    function collapse() {
        expandTimer.stop();
        root.expanded = false;
    }

    // The launcher closed: the rail and its menus close with it.
    function reset() {
        userMenu.close();
        powerMenu.close();
        root.collapse();
    }

    function openFolder(location) {
        if (location === undefined || location === null || location.length === 0) {
            return;
        }

        // Qt.labs.platform's StandardPaths already returns a file:// URL. Prefixing
        // it again produced file://file:///home/... whose host made KIO look for a
        // remote location (it tried an SMB share instead of the local folder).
        // A URL of another scheme (remote:/, Dolphin's Network) goes as it is.
        const value = String(location);

        Qt.openUrlExternally(/^[a-z]+:/.test(value) ? value : "file://" + value.replace(/ /g, "%20"));
    }

    Style {
        id: w10Colors
    }

    KCoreAddons.KUser {
        id: kuser
    }

    // System actions (lock, log out, suspend, reboot, shutdown) come from the same Kicker
    // model Kickoff uses, so that labels and availability match the session.
    Kicker.SystemModel {
        id: systemModel
    }

    // Maps a Kicker system action id ("lock-screen", "logout", "suspend",
    // "shutdown", "reboot") to the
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

    // Windows 10 opens the rail once the pointer rests on it.
    Timer {
        id: expandTimer
        interval: 600
        onTriggered: root.expanded = true
    }

    // The rail itself: as wide as the slot while closed, wider (over the
    // applications list) while open.
    Item {
        id: pane

        height: parent.height
        width: root.expanded ? root.expandedWidth : root.collapsedWidth
        clip: true

        // On the rail itself, which widens as it opens: on the slot alone,
        // moving onto the open part closed it.
        HoverHandler {
            id: railHover
            onHoveredChanged: {
                if (railHover.hovered) {
                    expandTimer.restart();
                } else {
                    root.collapse();
                }
            }
        }

        // The open rail lies over the applications list: a press on its
        // empty part stops here instead of reaching the list.
        TapHandler {
            gesturePolicy: TapHandler.WithinBounds
            acceptedButtons: Qt.AllButtons
        }
        // Nor does the wheel scroll the list under it (the handler only
        // takes the wheel: no target to move).
        WheelHandler {
            enabled: root.open
            target: null
        }

        Behavior on width {
            NumberAnimation {
                duration: Kirigami.Units.longDuration
                easing.type: Easing.OutCubic
            }
        }

        // Opaque even while the menu is translucent: the list must not show
        // through the open rail.
        Surface {
            anchors.fill: parent
            visible: root.open
            imagePath: "solid/widgets/windowsmodern-surfaces"
            elementId: "start-pane"
            fallback: w10Colors.pane
        }

        Label {
            x: 50
            y: 28 - Math.round(height / 2)
            opacity: root.expanded ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
            font.pixelSize: 15
            font.bold: true
            color: w10Colors.text
            text: root.tr("START")
        }

        RailButton {
            id: menuButton

            y: 5
            text: root.expanded ? root.tr("Collapse") : root.tr("Expand")
            glyph: "application-menu-symbolic"
            showLabel: false
            onClicked: {
                expandTimer.stop();
                root.expanded = !root.expanded;
            }
        }

        Column {
            anchors.bottom: parent.bottom
            width: parent.width

            RailButton {
                id: userButton

                visible: root.userButtonVisible
                face: true
                text: kuser.fullName || kuser.loginName
                // Toggles the menu, and leaves the rail as it is (open or not).
                onClicked: userMenu.toggle()

                RailMenu {
                    id: userMenu

                    x: -userButton.mapToItem(root, 0, 0).x
                    y: -height - 4
                    entries: [
                        {
                            text: root.tr("Change account settings"),
                            glyph: "preferences-system-users-symbolic",
                            run: () => {
                                root.collapse();
                                KCM.KCMLauncher.openSystemSettings("kcm_users");
                            }
                        },
                        { text: root.tr("Lock"), glyph: "system-lock-screen-symbolic", action: "lock-screen" },
                        { text: root.tr("Sign out"), glyph: "system-log-out-symbolic", action: "logout" }
                    ]
                }
            }

            FolderButton {
                id: documentsButton

                visible: root.documentsButtonVisible
                glyph: "folder-documents-symbolic"
                text: root.tr("Documents")
                location: Labs.StandardPaths.writableLocation(Labs.StandardPaths.DocumentsLocation)
            }

            FolderButton {
                id: downloadsButton

                visible: root.downloadsButtonVisible
                glyph: "folder-download-symbolic"
                text: root.tr("Downloads")
                location: Labs.StandardPaths.writableLocation(Labs.StandardPaths.DownloadLocation)
            }

            FolderButton {
                id: musicButton

                visible: root.musicButtonVisible
                glyph: "folder-music-symbolic"
                text: root.tr("Music")
                location: Labs.StandardPaths.writableLocation(Labs.StandardPaths.MusicLocation)
            }

            FolderButton {
                id: picturesButton

                visible: root.picturesButtonVisible
                glyph: "folder-pictures-symbolic"
                text: root.tr("Pictures")
                location: Labs.StandardPaths.writableLocation(Labs.StandardPaths.PicturesLocation)
            }

            FolderButton {
                id: videosButton

                visible: root.videosButtonVisible
                glyph: "folder-videos-symbolic"
                text: root.tr("Videos")
                location: Labs.StandardPaths.writableLocation(Labs.StandardPaths.MoviesLocation)
            }

            // Dolphin's Network place.
            FolderButton {
                id: networkButton

                visible: root.networkButtonVisible
                glyph: "network-workgroup-symbolic"
                text: root.tr("Network")
                location: "remote:/"
            }

            FolderButton {
                id: homeButton

                visible: root.homeButtonVisible
                glyph: "user-home-symbolic"
                text: root.tr("Home Folder")
                location: Labs.StandardPaths.writableLocation(Labs.StandardPaths.HomeLocation)
            }

            RailButton {
                id: settingsButton

                visible: root.settingsButtonVisible
                glyph: "preferences-system-symbolic"
                text: root.tr("System Settings")
                onClicked: {
                    root.collapse();
                    KCM.KCMLauncher.openSystemSettings("");
                }
            }

            RailButton {
                id: powerButton

                glyph: "system-shutdown-symbolic"
                text: root.tr("Power")
                // Toggles the menu, and leaves the rail as it is (open or not).
                onClicked: powerMenu.toggle()

                RailMenu {
                    id: powerMenu

                    x: -powerButton.mapToItem(root, 0, 0).x
                    y: -height - 4
                    entries: [
                        { text: root.tr("Suspend"), glyph: "system-suspend-symbolic", action: "suspend" },
                        { text: root.tr("Shut Down"), glyph: "system-shutdown-symbolic", action: "shutdown" },
                        { text: root.tr("Restart"), glyph: "system-reboot-symbolic", action: "reboot" }
                    ]
                }
            }
        }
    }

    // The open rail's shadow on the list.
    Rectangle {
        x: pane.width
        width: 12
        height: parent.height
        visible: root.open
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: w10Colors.shadow }
            GradientStop { position: 1; color: "transparent" }
        }
    }

    // Windows 10's rail menu (account, power). Each entry runs either
    // `run`, a function, or `action`, one of Kicker's system actions,
    // enabled when the session offers it.
    component RailMenu: T.Popup {
        id: menu

        property var entries: []

        function toggle() {
            if (menu.opened) {
                menu.close();
            } else {
                menu.open();
            }
        }

        width: 258
        implicitHeight: menuColumn.implicitHeight + 2 + 10
        padding: 0
        modal: false
        focus: true
        // Not on a press on the power button itself: its click closes the
        // menu (closed by the press, the click opened it again).
        closePolicy: T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutsideParent

        background: Item {
            Surface {
                anchors.fill: parent
                imagePath: "solid/widgets/windowsmodern-surfaces"
                elementId: "start-popup"
                fallback: w10Colors.popup
            }
            Rectangle {
                anchors.fill: parent
                color: "transparent"
                border.width: 1
                border.color: w10Colors.menuBorder
            }
        }

        contentItem: Item {
            Column {
                id: menuColumn

                x: 1
                y: 1 + 5
                width: menu.width - 2

                Repeater {
                    model: menu.entries

                    delegate: Item {
                        id: row

                        required property var modelData
                        readonly property bool available: modelData.run !== undefined
                            || root.systemActionIndexes[modelData.action] !== undefined

                        width: menuColumn.width
                        height: 32
                        opacity: row.available ? 1 : 0.4
                        // Windows 10 presses a menu row down a little.
                        scale: rowTap.pressed ? 0.97 : 1

                        Accessible.role: Accessible.MenuItem
                        Accessible.name: row.modelData.text
                        Accessible.onPressAction: row.trigger()

                        function trigger() {
                            if (!row.available) {
                                return;
                            }
                            menu.close();
                            if (row.modelData.run !== undefined) {
                                row.modelData.run();
                            } else {
                                systemModel.trigger(root.systemActionIndexes[row.modelData.action], "", null);
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            visible: row.available && (rowHover.hovered || rowTap.pressed)
                            color: rowTap.pressed ? w10Colors.pressed : w10Colors.hover
                        }
                        Glyph {
                            source: row.modelData.glyph
                            x: 22 - 1 - width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            color: w10Colors.text
                        }
                        Label {
                            x: 42 - 1
                            width: parent.width - x - 16
                            anchors.verticalCenter: parent.verticalCenter
                            color: w10Colors.text
                            text: row.modelData.text
                        }
                        HoverHandler {
                            id: rowHover
                        }
                        TapHandler {
                            id: rowTap
                            // Takes the press (nothing beneath gets it) and
                            // runs on a release over the row, as a button.
                            gesturePolicy: TapHandler.ReleaseWithinBounds
                            onTapped: row.trigger()
                        }
                    }
                }
            }
        }
    }

    // A rail button that opens a folder (a path or a URL) in the file manager.
    component FolderButton: RailButton {
        property string location

        onClicked: {
            root.collapse();
            root.openFolder(location);
        }
    }

    // A rail button: the whole rail's width, 48 px tall, lit while hovered
    // and more so while pressed (Windows 10: lighter in dark mode, darker
    // in light).
    component RailButton: Item {
        id: button

        // The accessible name; also the shown name unless `label` is set.
        property string text
        property string label: text
        property string glyph
        property bool face: false
        property bool showLabel: true
        signal clicked()

        width: pane.width
        height: 48

        Accessible.role: Accessible.Button
        Accessible.name: button.text
        Accessible.onPressAction: button.clicked()

        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            visible: buttonHover.hovered || buttonTap.pressed
            color: buttonTap.pressed ? w10Colors.pressed : w10Colors.hover
        }

        Glyph {
            visible: !button.face
            source: button.glyph
            x: 25 - width / 2
            anchors.verticalCenter: parent.verticalCenter
            color: w10Colors.text
        }

        // The account's picture, or Windows 10's grey head and shoulders.
        Item {
            visible: button.face
            width: 20
            height: 20
            x: 25 - width / 2
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                id: faceCircle
                anchors.fill: parent
                radius: width / 2
                color: w10Colors.dark ? "#BFBFBF" : "#7A7A7A"
                visible: facePicture.status !== Image.Ready
            }
            Glyph {
                visible: faceCircle.visible
                anchors.centerIn: parent
                width: 16
                height: 16
                source: "user-symbolic"
                color: w10Colors.dark ? "#1F1F1F" : "#E4E4E4"
            }
            Image {
                id: facePicture
                anchors.fill: parent
                source: button.face ? kuser.faceIconUrl : ""
                sourceSize: Qt.size(40, 40)
                fillMode: Image.PreserveAspectCrop
                visible: false
                cache: false
            }
            OpacityMask {
                anchors.fill: parent
                visible: facePicture.status === Image.Ready
                source: facePicture
                maskSource: Rectangle {
                    width: 20
                    height: 20
                    radius: 10
                }
            }
        }

        Label {
            visible: button.showLabel
            x: 50
            width: parent.width - x - 8
            anchors.verticalCenter: parent.verticalCenter
            opacity: root.expanded ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
            font.pixelSize: 15
            color: w10Colors.text
            text: button.label
        }

        HoverHandler {
            id: buttonHover
        }
        TapHandler {
            id: buttonTap
            // Takes the press (nothing beneath gets it) and runs on a
            // release over the button, as a button.
            gesturePolicy: TapHandler.ReleaseWithinBounds
            onTapped: button.clicked()
        }
    }
}
