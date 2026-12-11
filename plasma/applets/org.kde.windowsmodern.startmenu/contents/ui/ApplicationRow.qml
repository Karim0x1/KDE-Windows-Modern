/*
    SPDX-FileCopyrightText: 2024 Karim

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

/**
 * Presentation of a single row of the applications / search results lists.
 * Only shows an icon and one or two lines of text; all the interaction is
 * handled by the list delegates.
 */
RowLayout {
    id: root

    property string displayName: ""
    property string description: ""
    property url decoration: ""
    property bool descriptionVisible: false
    // Whether the description does not fit in the row (the tooltip then shows it in
    // full). Exposed for the tests as well.
    readonly property alias descriptionTruncated: descriptionLabel.truncated
    // Whether the pointer is over the row. Set by the delegate's MouseArea: a
    // HoverHandler added here does not work, the MouseArea being above it.
    property bool hovered: false
    /** Whether the tooltip must be shown: only for a description that does not fit. */
    readonly property bool descriptionTooltipRequested: root.hovered && descriptionLabel.truncated
    property int iconSize: Kirigami.Units.iconSizes.smallMedium
    // Held down: the icon and name shrink a little, as on Windows 10 (the
    // row's highlight is win10/ListHighlight.qml).
    property bool pressed: false

    scale: root.pressed ? 0.98 : 1

    readonly property alias iconItem: icon

    spacing: Kirigami.Units.largeSpacing

    Kirigami.Icon {
        id: icon

        implicitWidth: root.iconSize
        implicitHeight: root.iconSize
        Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
        Layout.leftMargin: Kirigami.Units.largeSpacing + Kirigami.Units.smallSpacing

        animated: false
        selected: false
        source: root.decoration
    }

    ColumnLayout {
        Layout.fillWidth: true
        Layout.rightMargin: Kirigami.Units.largeSpacing + Kirigami.Units.smallSpacing
        spacing: 0

        PlasmaComponents.Label {
            Layout.fillWidth: true
            text: root.displayName
            horizontalAlignment: Text.AlignLeft
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            maximumLineCount: 1
        }

        PlasmaComponents.Label {
            id: descriptionLabel

            Layout.fillWidth: true
            visible: root.descriptionVisible
            text: root.description
            font: Kirigami.Theme.smallFont
            opacity: 0.75
            elide: Text.ElideRight
            maximumLineCount: 1
        }
    }

}
