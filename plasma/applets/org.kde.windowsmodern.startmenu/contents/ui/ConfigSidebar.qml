/*
    SPDX-FileCopyrightText: 2024 Karim

    SPDX-License-Identifier: GPL-2.0-or-later

    Page de configuration « Sidebar buttons » : quels boutons afficher dans la barre
    latérale. Une page à part, pour que son titre soit présenté comme celui de la
    page « General ».
*/

import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami

KCM.SimpleKCM {
    id: root

    property alias cfg_showUserButton: userButton.checked
    property alias cfg_showDownloadsButton: downloadsButton.checked
    property alias cfg_showHomeButton: homeButton.checked
    property alias cfg_showSettingsButton: settingsButton.checked

    // Plasma sets every entry of main.xml, and its default, on each page:
    // entries without a control here are declared so that it does not warn.
    property bool cfg_showUserButtonDefault
    property bool cfg_showDownloadsButtonDefault
    property bool cfg_showHomeButtonDefault
    property bool cfg_showSettingsButtonDefault
    property string cfg_icon
    property string cfg_iconDefault
    property bool cfg_showListDescriptions
    property bool cfg_showListDescriptionsDefault
    property bool cfg_showResultDescriptions
    property bool cfg_showResultDescriptionsDefault
    property bool cfg_showRecentAdditions
    property bool cfg_showRecentAdditionsDefault
    property int cfg_applicationIconSize
    property int cfg_applicationIconSizeDefault
    property int cfg_favoriteIconSize
    property int cfg_favoriteIconSizeDefault

    Kirigami.FormLayout {
        QQC2.CheckBox {
            id: userButton

            text: i18nc("@option:check", "User settings")
            checked: Plasmoid.configuration.showUserButton
        }

        QQC2.CheckBox {
            id: downloadsButton

            text: i18nc("@option:check", "Downloads")
            checked: Plasmoid.configuration.showDownloadsButton
        }

        QQC2.CheckBox {
            id: homeButton

            text: i18nc("@option:check", "Home folder")
            checked: Plasmoid.configuration.showHomeButton
        }

        QQC2.CheckBox {
            id: settingsButton

            text: i18nc("@option:check", "System settings")
            checked: Plasmoid.configuration.showSettingsButton
        }
    }
}
