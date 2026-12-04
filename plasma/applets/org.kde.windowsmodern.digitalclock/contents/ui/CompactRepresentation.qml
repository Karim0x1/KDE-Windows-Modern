/*
    SPDX-FileCopyrightText: 2026 Jeysef

    SPDX-License-Identifier: GPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import org.kde.plasma.plasmoid
import org.kde.plasma.clock as PlasmaClock
import org.kde.plasma.private.digitalclock as DigitalClockPrivate
import org.kde.kirigami as Kirigami

import "code/dateformat.js" as DateFormat

MouseArea {
    id: main
    objectName: "windowsmodern-digitalclock-compactrepresentation"

    activeFocusOnTab: true
    hoverEnabled: true

    Layout.fillWidth: false
    Layout.fillHeight: true

    required property var plasmoidItem

    readonly property real panelHeight: parent ? parent.height : height

    // The panel insets applets from its edges; Windows 10's clock spans
    // the taskbar's whole height. The applet container tells how far.
    readonly property var containerMargins: {
        for (let item = main.parent; item; item = item.parent) {
            if (item.isAppletContainer) {
                return item.getMargins;
            }
        }
        return undefined;
    }
    readonly property real insetTop: containerMargins ? containerMargins("top", true) : 0
    readonly property real insetBottom: containerMargins ? containerMargins("bottom", true) : 0
    // The taskbar's height, and where it starts above this item.
    readonly property real barHeight: panelHeight + insetTop + insetBottom

    // Plasma marks an open applet with the theme's active-tab frame (a
    // blue line); Windows 10 only keeps the clock lit (below).
    readonly property Item appletWrapper: {
        for (let item = main.parent; item; item = item.parent) {
            if (item.expandedFeedback !== undefined) {
                return item;
            }
        }
        return null;
    }
    Binding {
        target: main.appletWrapper ? main.appletWrapper.expandedFeedback : null
        when: target !== null
        property: "visible"
        value: false
    }

    // The panel sizes applets from their Layout hints; without them the
    // clock got a square cell and a full-year date overflowed it. As on
    // Windows 10, 6 px either side of the widest line's ink (70 px for
    // "04/12/2026").
    implicitWidth: Math.max(timeLabel.inkWidth, dateLabel.visible ? dateLabel.inkWidth : 0,
                            timeZoneLabel.visible ? timeZoneLabel.inkWidth : 0) + 12
    implicitHeight: panelHeight
    Layout.minimumWidth: implicitWidth
    Layout.preferredWidth: implicitWidth

    // Font configured by the user, or the system font's family at the
    // regular weight, as Windows 10 draws the clock.
    readonly property font baseFont: {
        if (Plasmoid.configuration.autoFontAndSize || Plasmoid.configuration.fontFamily.length === 0) {
            return Qt.font({ family: Kirigami.Theme.defaultFont.family });
        } else {
            return Qt.font({
                family: Plasmoid.configuration.fontFamily,
                pointSize: Plasmoid.configuration.fontSize,
                weight: Plasmoid.configuration.fontWeight,
                styleName: Plasmoid.configuration.fontStyleName,
                italic: Plasmoid.configuration.italicText
            });
        }
    }

    readonly property string timezoneString: {
        const showTimezone = Plasmoid.configuration.showLocalTimezone
            || (Plasmoid.configuration.lastSelectedTimezone !== "Local"
                && !clock.isSystemTimeZone);

        if (!showTimezone) {
            return "";
        }

        switch (Plasmoid.configuration.displayTimezoneFormat) {
        case 0: // Code
            return clock.timeZoneCode;
        case 1: // City
            return DigitalClockPrivate.TimeZonesI18n.i18nCity(clock.timeZone);
        case 2: // Offset from UTC time
            return clock.timeZoneOffset;
        }
        return "";
    }

    readonly property bool showDate: Plasmoid.configuration.showDate
    readonly property bool showTimezone: timezoneString.length > 0

    readonly property int lineCount: 1 + (showDate ? 1 : 0) + (showTimezone ? 1 : 0)

    // Windows 10's taskbar clock (measured at 100%): Segoe UI 12 px,
    // regular, laid out on whole pixels; lines 19 px apart, centred on the
    // taskbar (baselines on rows 15 and 34 of a 40 px taskbar). The text
    // only shrinks when the panel is too thin to stack the lines.
    readonly property int linePixelSize: {
        const wanted = Plasmoid.configuration.autoFontAndSize
            ? 12
            : pointToPixel(Plasmoid.configuration.fontSize);
        // The lines' ink (19/12 px apart, about 1.1 px of ink per px of
        // font for the last line) must fit the taskbar with 1 px to spare.
        const fits = Math.floor((barHeight - 2) / ((lineCount - 1) * 19 / 12 + 1.1));
        return Math.max(6, Math.min(wanted, fits));
    }
    readonly property real lineSpacing: Math.round(linePixelSize * 19 / 12)
    // Centred on the taskbar, not on this item.
    readonly property real firstBaseline: Math.round(barHeight / 2 + linePixelSize * 4.5 / 12
                                                     - (lineCount - 1) / 2 * lineSpacing) - insetTop

    function pointToPixel(pointSize: int): int {
        const pixelsPerInch = Screen.pixelDensity * 25.4;
        return Math.round(pointSize / 72 * pixelsPerInch);
    }

    function dateFormatter(d: date): string {
        const format = Plasmoid.configuration.dateFormat;
        if (format === "custom") {
            return Qt.locale().toString(d, Plasmoid.configuration.customDateFormat);
        } else if (format === "isoDate") {
            return Qt.formatDate(d, Qt.ISODate);
        } else if (format === "longDate") {
            return Qt.formatDate(d, Qt.locale(), Locale.LongFormat);
        } else {
            return Qt.locale().toString(d, DateFormat.shortDateFullYear(Qt.locale().dateFormat(Locale.ShortFormat)));
        }
    }

    Accessible.role: Accessible.Button
    Accessible.name: timeLabel.text + (dateLabel.visible ? ", " + dateLabel.text : "")

    acceptedButtons: Qt.LeftButton

    onClicked: mouse => {
        if (mouse.button === Qt.LeftButton) {
            plasmoidItem.expanded = !plasmoidItem.expanded;
        }
    }

    // Windows 10 closes the flyout on any click outside it. Plasma closes
    // it only when another window takes focus, and the panel never does:
    // while the flyout is open, presses anywhere on our panel (other than
    // on the clock, which toggles it) close it, and go on to whatever is
    // under them.
    readonly property var panelWindow: Window.window
    MouseArea {
        parent: main.panelWindow ? main.panelWindow.contentItem : main
        anchors.fill: parent
        z: 1000000
        enabled: main.plasmoidItem.expanded
        visible: enabled
        acceptedButtons: Qt.AllButtons
        onPressed: mouse => {
            if (!main.contains(mapToItem(main, mouse.x, mouse.y))) {
                main.plasmoidItem.expanded = false;
            }
            mouse.accepted = false;
        }
    }

    PlasmaClock.Clock {
        id: clock
        timeZone: Plasmoid.configuration.lastSelectedTimezone
        trackSeconds: Plasmoid.configuration.showSeconds === 2 // Always
    }

    // Windows 10's taskbar light, over the taskbar's colour: hovered, and
    // while the flyout is open (#272727 on #101010 dark, #F5F5F5 on
    // #EEEEEE light).
    Rectangle {
        anchors.fill: parent
        anchors.topMargin: -main.insetTop
        anchors.bottomMargin: -main.insetBottom
        readonly property bool isDark: {
            const bg = Kirigami.Theme.backgroundColor;
            return (bg.r * 0.299 + bg.g * 0.587 + bg.b * 0.114) < 0.5;
        }
        color: isDark ? Qt.rgba(1, 1, 1, 0.098) : Qt.rgba(1, 1, 1, 0.41)
        visible: main.containsMouse || main.plasmoidItem.expanded || main.activeFocus
    }

    // One line of the clock, placed by its baseline.
    component ClockLine: Text {
        id: line
        required property int lineIndex
        readonly property real inkWidth: Math.ceil(inkMetrics.tightBoundingRect.width)

        width: main.width
        y: main.firstBaseline + lineIndex * main.lineSpacing - baselineOffset
        horizontalAlignment: Text.AlignHCenter
        textFormat: Text.PlainText
        color: Kirigami.Theme.textColor
        // Rasterised by FreeType at the screen's own pixel size, fully
        // hinted as on Windows: sharp at any scale. Curve and distance-field
        // rendering are never pixel-snapped (soft). Plasma's text is
        // greyscale, like Windows 10's shell, by fontconfig
        // (scripts/install-fonts.sh), not here.
        renderType: Text.NativeRendering
        font {
            family: main.baseFont.family
            weight: main.baseFont.weight
            italic: main.baseFont.italic
            styleName: main.baseFont.styleName
            pixelSize: main.linePixelSize
            hintingPreference: Font.PreferFullHinting
        }

        TextMetrics {
            id: inkMetrics
            font: line.font
            text: line.text
        }
    }

    ClockLine {
        id: timeLabel
        lineIndex: 0
        text: Qt.locale().toString(clock.dateTime, Plasmoid.configuration.showSeconds === 2 ? root.timeFormatWithSeconds : root.timeFormat)
    }

    ClockLine {
        id: dateLabel
        visible: main.showDate
        lineIndex: 1
        text: main.dateFormatter(clock.dateTime)
    }

    ClockLine {
        id: timeZoneLabel
        visible: main.showTimezone
        lineIndex: main.showDate ? 2 : 1
        text: main.timezoneString
    }
}
