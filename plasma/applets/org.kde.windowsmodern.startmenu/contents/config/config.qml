/*
    SPDX-FileCopyrightText: 2024 Karim

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick

import org.kde.plasma.configuration as PlasmaConfig

PlasmaConfig.ConfigModel {
    PlasmaConfig.ConfigCategory {
        name: i18nc("@title:group for configuration dialog page", "General")
        icon: "preferences-desktop-plasma"
        source: "ConfigGeneral.qml"
    }

    PlasmaConfig.ConfigCategory {
        name: i18nc("@title:group for configuration dialog page", "Sidebar buttons")
        icon: "preferences-system"
        source: "ConfigSidebar.qml"
    }
}
