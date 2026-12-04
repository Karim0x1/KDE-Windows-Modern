/*
    SPDX-FileCopyrightText: 2015 Martin Klapetek <mklapetek@kde.org>
    SPDX-FileCopyrightText: 2023 ivan tkachenko <me@ratijas.tk>
    SPDX-FileCopyrightText: 2026 Jeysef

    SPDX-License-Identifier: GPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCMUtils

// Windows 10's calendar has no week numbers and no events (its agenda is
// left out), so the first day of the week is all there is to choose.
KCMUtils.SimpleKCM {
    id: calendarPage

    property int cfg_firstDayOfWeek

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: firstDayOfWeekCombo

            Kirigami.FormData.label: i18nc("@label:listbox", "First day of week:")
            Layout.fillWidth: true

            textRole: "text"
            model: [-1, 0, 1, 5, 6].map(day => ({
                day,
                text: day === -1 ? i18nc("@item:inlistbox first day of week option", "Use region defaults") : Qt.locale().dayName(day),
            }))
            onActivated: index => {
                calendarPage.cfg_firstDayOfWeek = model[index].day;
            }
            currentIndex: model.findIndex(item => item.day === calendarPage.cfg_firstDayOfWeek)
        }
    }
}
