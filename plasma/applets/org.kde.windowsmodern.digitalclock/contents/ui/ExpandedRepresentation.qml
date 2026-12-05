/*
    SPDX-FileCopyrightText: 2026 Jeysef
    SPDX-FileCopyrightText: 2026 Windows Modern contributors

    SPDX-License-Identifier: GPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import org.kde.plasma.plasmoid
import org.kde.plasma.clock as PlasmaClock
import org.kde.plasma.private.digitalclock as DigitalClockPrivate
import org.kde.kcmutils as KCMUtils
import org.kde.kirigami as Kirigami
import org.kde.ksvg as KSvg
import org.kde.plasma.core as PlasmaCore

// Windows 10's clock and calendar flyout, measured in a Windows 10 VM at
// 100%: 360 x 495 px, flat (#1F1F1F dark, #E4E4E4 light), against the
// taskbar, with a 1 px translucent border on its other sides. The big
// time and the long date, a line, the calendar, and a "Date and time
// settings" link at the bottom left, where
// Windows 10 first had it (later versions put an agenda there: left out).
Item {
    id: expandedRoot

    Win10Palette { id: win10 }

    // The popup window, once Plasma has put us in it (until then, and when
    // it gives us back, our window is the panel's). Plasma draws the
    // theme's frame round its content; the flyout covers the whole window,
    // frame included, so it is flat and square, as on Windows 10.
    readonly property var popup: Window.window && ("removeBorderStrategy" in Window.window) ? Window.window : null

    // Additional clocks (Time Zones settings) are listed under the date
    // and push the rest of the flyout down.
    readonly property var otherTimeZones: root.selectedTimeZonesDeduplicatingExplicitLocalTimeZone()
        .filter(tz => tz !== "Local" && tz !== root.currentTimeZone)
    readonly property int clockRowHeight: 20
    readonly property int clocksHeight: otherTimeZones.length > 0 ? otherTimeZones.length * clockRowHeight + 8 : 0

    readonly property int flyoutWidth: 360
    readonly property int flyoutHeight: 495 + clocksHeight

    // Windows 10's flyout border: 1 px of translucent grey along the sides
    // away from the taskbar and the screen's edge, outside the 360 x 495
    // px. The window holds it: one more column on the left and row on top.
    // Its colour is the theme's ("flyout" in widgets/windowsmodern-
    // surfaces.svg), shared with the taskbar's jump list.
    readonly property int borderWidth: 1
    readonly property int windowWidth: flyoutWidth + borderWidth
    readonly property int windowHeight: flyoutHeight + borderWidth

    // Our size inside the theme's frame, and inside the 1 px line Plasma
    // adds between a panel and its popups (the flyout covers both; Windows
    // 10 has no such line): together they make the flyout.
    readonly property var popupContent: popup ? popup.mainItem : null
    readonly property real separatorWidth: popupContent && popupContent.extraWidth !== undefined ? popupContent.extraWidth : 0
    readonly property real separatorHeight: popupContent && popupContent.extraHeight !== undefined ? popupContent.extraHeight : 0
    readonly property real contentWidth: windowWidth - separatorWidth
                                         - (popup ? popup.leftPadding + popup.rightPadding : 0)
    readonly property real contentHeight: windowHeight - separatorHeight
                                          - (popup ? popup.topPadding + popup.bottomPadding : 0)
    Layout.minimumWidth: contentWidth
    Layout.preferredWidth: contentWidth
    Layout.maximumWidth: contentWidth
    Layout.minimumHeight: contentHeight
    Layout.preferredHeight: contentHeight
    Layout.maximumHeight: contentHeight
    implicitWidth: contentWidth
    implicitHeight: contentHeight

    // No frame on the sides that touch the taskbar or the screen's edges.
    Binding {
        target: expandedRoot.popup
        when: expandedRoot.popup !== null
        property: "removeBorderStrategy"
        value: 0x1 | 0x2 // AtScreenEdges | AtPanelEdges
    }

    // The theme's surfaces follow the panel's opacity, as every popup of a
    // panel applet does: solid/ while the panel is opaque, else the plain
    // file (translucent/ while KWin's Blur effect is on).
    readonly property string surfacesPath: (Plasmoid.containmentDisplayHints & PlasmaCore.Types.ContainmentPrefersOpaqueBackground)
        ? "solid/widgets/windowsmodern-surfaces" : "widgets/windowsmodern-surfaces"

    // The theme's solid frame (same margins as the others), whose mask
    // (the region KWin blurs behind the window) is square: the other
    // frames' masks have Windows 11's rounded corners, and the square
    // border showed the desktop blurred along its edges but sharp in its
    // corners.
    Binding {
        target: expandedRoot.popup
        when: expandedRoot.popup !== null
        property: "backgroundHints"
        value: 1 // PlasmaWindow.SolidBackground
    }

    // The theme's frame is an item in the (transparent) popup window: hidden,
    // so the border shows what is behind the flyout, as on Windows 10.
    // KWin still draws the window's shadow.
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
        target: expandedRoot.themeFrame
        when: target !== null
        property: "visible"
        value: false
    }

    // Plasma's line against the panel: under the flyout, but it would show
    // through the border's last pixel.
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
        target: expandedRoot.panelLine
        when: target !== null
        property: "visible"
        value: false
    }

    onPopupChanged: {
        if (popup) {
            calendarView.forceActiveFocus();
        }
    }

    // Text placed by its baseline and its first pixel of ink.
    component HeaderText: Text {
        id: headerText
        property int baselineY
        property int inkLeft: 24
        x: inkLeft - Math.round(inkMetrics.tightBoundingRect.x)
        y: baselineY - baselineOffset
        textFormat: Text.PlainText
        // Rasterised by FreeType at the screen's own pixel size, fully
        // hinted as on Windows: sharp at any scale. Curve and distance-field
        // rendering are never pixel-snapped (soft). Plasma's text is
        // greyscale, like Windows 10's shell, by fontconfig
        // (scripts/install-fonts.sh), not here.
        renderType: Text.NativeRendering
        font.family: Kirigami.Theme.defaultFont.family
        font.hintingPreference: Font.PreferFullHinting
        TextMetrics {
            id: inkMetrics
            font: headerText.font
            text: headerText.text
        }
    }

    // A link as Windows 10 draws one: accent shade, grey when hovered,
    // dimmer when pressed, the hand cursor.
    component Link: HeaderText {
        id: link
        signal activated()
        font.pixelSize: 14
        color: linkArea.containsPress ? win10.textDim
             : linkArea.containsMouse ? win10.textMedium : win10.link
        Accessible.role: Accessible.Link
        Accessible.name: text
        Accessible.onPressAction: link.activated()
        MouseArea {
            id: linkArea
            anchors.fill: parent
            anchors.margins: -2
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: link.activated()
        }
    }

    Item {
        parent: flyout.parent
        z: flyout.z
        width: expandedRoot.windowWidth
        height: expandedRoot.windowHeight
        KSvg.FrameSvgItem {
            anchors.fill: parent
            imagePath: expandedRoot.surfacesPath
            prefix: "flyout"
            enabledBorders: KSvg.FrameSvg.LeftBorder | KSvg.FrameSvg.TopBorder
        }
    }

    Item {
        id: flyout
        parent: expandedRoot.popup ? expandedRoot.popup.contentItem : expandedRoot
        // Over the theme's frame and Plasma's line against the panel.
        z: 1000
        x: expandedRoot.borderWidth
        y: expandedRoot.borderWidth
        width: expandedRoot.flyoutWidth
        height: expandedRoot.flyoutHeight

        // The flyout's grey ("clock-flyout" in the theme's surfaces),
        // opaque or translucent with the panel.
        KSvg.SvgItem {
            anchors.fill: parent
            imagePath: expandedRoot.surfacesPath
            elementId: "clock-flyout"
        }

        // ── Header: the time with seconds and the long date ──
        HeaderText {
            id: bigTime
            baselineY: 60
            // Segoe UI Light 46 px, with tabular figures as on Windows.
            font.pixelSize: 46
            font.weight: Font.Light
            font.features: { "tnum": 1 }
            color: win10.text
            text: Qt.locale().toString(root.currentTime, root.timeFormatWithSeconds)
        }

        // The long date: a link to today in the calendar.
        Link {
            baselineY: 87
            text: Qt.formatDate(root.currentTime, Qt.locale(), Locale.LongFormat)
            onActivated: calendarView.resetToToday()
        }

        // ── Additional clocks ──
        Repeater {
            model: expandedRoot.otherTimeZones
            delegate: Item {
                id: clockRow
                required property string modelData
                required property int index
                y: 97 + index * expandedRoot.clockRowHeight
                width: flyout.width
                height: expandedRoot.clockRowHeight

                PlasmaClock.Clock {
                    id: tzClock
                    timeZone: clockRow.modelData
                }

                HeaderText {
                    baselineY: 15
                    font.pixelSize: 14
                    color: win10.textMedium
                    text: DigitalClockPrivate.TimeZonesI18n.i18nCity(tzClock.timeZone)
                }
                HeaderText {
                    baselineY: 15
                    inkLeft: -1
                    x: flyout.width - 24 - width
                    font.pixelSize: 14
                    color: win10.text
                    text: root.formatTime(tzClock.dateTime, false) + root.formatOffset(tzClock.dateTime)
                }
            }
        }

        Rectangle {
            y: 111 + expandedRoot.clocksHeight
            width: flyout.width
            height: 1
            color: win10.separator
        }

        // ── Calendar ──
        CalendarView {
            id: calendarView
            y: expandedRoot.clocksHeight
            width: flyout.width
            height: 495
            focus: true
        }

        // ── Bottom left: the system's date and time settings ──
        Link {
            baselineY: 477 + expandedRoot.clocksHeight
            font.pixelSize: 15
            text: i18nc("@action:button opens the system's date and time settings", "Date and time settings")
            onActivated: {
                KCMUtils.KCMLauncher.openSystemSettings("kcm_clock");
                root.expanded = false;
            }
        }
    }
}
