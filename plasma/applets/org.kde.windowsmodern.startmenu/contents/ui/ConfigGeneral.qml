/*
    SPDX-FileCopyrightText: 2024 Karim

    SPDX-License-Identifier: GPL-2.0-or-later

    Configuration page. It is reached the native way (right click on the applet,
    then "Configure W10 Start Menu..."); there is deliberately no button for it in
    the launcher itself.
*/

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

KCM.SimpleKCM {
    id: root

    property alias cfg_showListDescriptions: listDescriptions.checked
    property alias cfg_showResultDescriptions: resultDescriptions.checked
    property alias cfg_showRecentAdditions: recentAdditions.checked
    property alias cfg_applicationIconSize: applicationIconSize.currentIndex
    property alias cfg_favoriteIconSize: favoriteIconSize.currentIndex

    // Plasma sets every entry of main.xml, and its default, on each page:
    // entries without a control here are declared so that it does not warn.
    property string cfg_icon
    property string cfg_iconDefault
    property bool cfg_showListDescriptionsDefault
    property bool cfg_showResultDescriptionsDefault
    property bool cfg_showRecentAdditionsDefault
    property int cfg_applicationIconSizeDefault
    property int cfg_favoriteIconSizeDefault
    property bool cfg_showUserButton
    property bool cfg_showUserButtonDefault
    property bool cfg_showDownloadsButton
    property bool cfg_showDownloadsButtonDefault
    property bool cfg_showHomeButton
    property bool cfg_showHomeButtonDefault
    property bool cfg_showSettingsButton
    property bool cfg_showSettingsButtonDefault

    Kirigami.FormLayout {
        QQC2.CheckBox {
            id: listDescriptions

            Kirigami.FormData.label: i18nc("@label:checkBox", "Descriptions:")
            text: i18nc("@option:check", "In the applications list")
            checked: Plasmoid.configuration.showListDescriptions
        }

        QQC2.CheckBox {
            id: resultDescriptions

            text: i18nc("@option:check", "In the search results (applications only)")
            checked: Plasmoid.configuration.showResultDescriptions
        }

        QQC2.CheckBox {
            id: recentAdditions

            Kirigami.FormData.label: i18nc("@label:checkBox", "Applications list:")
            text: i18nc("@option:check", "Show the recent additions section at the top")
            checked: Plasmoid.configuration.showRecentAdditions
        }


        QQC2.ComboBox {
            id: favoriteIconSize

            Kirigami.FormData.label: i18nc("@label:listbox", "Favorite tiles:")
            model: [
                i18nc("@item:inlistbox favorite icon size", "Small"),
                i18nc("@item:inlistbox favorite icon size", "Medium"),
                i18nc("@item:inlistbox favorite icon size", "Large")
            ]
            currentIndex: Plasmoid.configuration.favoriteIconSize
        }

        QQC2.ComboBox {
            id: applicationIconSize

            Kirigami.FormData.label: i18nc("@label:listbox", "Application icons:")
            model: [
                i18nc("@item:inlistbox application icon size", "Small"),
                i18nc("@item:inlistbox application icon size", "Medium")
            ]
            currentIndex: Plasmoid.configuration.applicationIconSize
        }

    }
}
