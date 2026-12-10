/*
    SPDX-FileCopyrightText: 2026 Jeysef
    SPDX-FileCopyrightText: 2026 Windows Modern contributors

    SPDX-License-Identifier: GPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick

import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

import "Calendar.js" as Calendar

// Windows 10's calendar, under the flyout's header: the month title with
// its two paging chevrons, then the month, year or decade grid. Every
// position is the flyout's own (x from its left edge, y from its top),
// measured in a Windows 10 VM at 100%; ExpandedRepresentation.qml places
// this item over the whole flyout.
Item {
    id: calendarView

    Win10Palette { id: win10 }

    // Zoom levels: clicking the title zooms out, picking a tile zooms in.
    enum Zoom { Month, Year, Decade }

    // The applet root (main.qml): the clock and the popup's expanded state.
    readonly property var applet: root
    readonly property date today: applet.currentTime

    // Year/month currently displayed by the calendar (0-based month).
    property int displayedYear: today.getFullYear()
    property int displayedMonth: today.getMonth()
    property date selectedDate: today
    property int zoom: CalendarView.Zoom.Month

    readonly property int decadeStart: Math.floor(displayedYear / 10) * 10

    readonly property int firstDayOfWeek: Plasmoid.configuration.firstDayOfWeek > -1
        ? Plasmoid.configuration.firstDayOfWeek
        : Qt.locale().firstDayOfWeek

    // ── Measured layout ──
    // Title: Segoe UI 15 px, 24 px from the left, its baseline on row 144.
    readonly property int titleBaseline: 144
    // Chevrons: 16 x 9 px glyphs at x 268 and 316, rows 133-141.
    readonly property int chevronTop: 133
    // Month: 7 x 6 cells of 46 x 40 px, 2 px apart, from (13, 197); the
    // day names (12 px) have their baseline on row 182, the days (15 px)
    // 24 px below their cell's top.
    readonly property int cellLeft: 13
    readonly property int dayTop: 197
    readonly property int dayWidth: 46
    readonly property int dayHeight: 40
    readonly property int dayNameBaseline: 182
    readonly property int dayBaseline: 24
    // Year and decade: 4 x 4 tiles of 82 x 70 px, 2 px apart, from
    // (13, 160); text (15 px) 41 px below a tile's top.
    readonly property int tileTop: 160
    readonly property int tileWidth: 82
    readonly property int tileHeight: 70
    readonly property int tileBaseline: 41
    readonly property int gap: 2
    readonly property int rowStep: dayHeight + gap
    readonly property int tileStep: tileHeight + gap

    focus: true

    // Back to today without sliding there.
    function showTodayAtOnce() {
        const pagers = [monthPager, yearPager, decadePager];
        for (const pager of pagers) {
            pager.jump = true;
        }
        resetToToday();
        for (const pager of pagers) {
            pager.sync();
        }
    }

    function resetToToday() {
        selectDate(today);
        zoom = CalendarView.Zoom.Month;
    }

    function selectDate(date) {
        displayedYear = date.getFullYear();
        displayedMonth = date.getMonth();
        selectedDate = date;
    }

    function shiftMonth(step) {
        const d = new Date(displayedYear, displayedMonth + step, 1);
        displayedYear = d.getFullYear();
        displayedMonth = d.getMonth();
    }

    // The chevrons, Page Up/Down and the wheel page by month, year or
    // decade, depending on the zoom level.
    function page(step) {
        switch (zoom) {
        case CalendarView.Zoom.Month:
            shiftMonth(step);
            break;
        case CalendarView.Zoom.Year:
            displayedYear += step;
            break;
        case CalendarView.Zoom.Decade:
            displayedYear += 10 * step;
            break;
        }
    }

    function zoomOut() {
        if (zoom < CalendarView.Zoom.Decade) {
            zoom++;
        }
    }

    // Like Windows, the flyout always opens on today's month.
    Connections {
        target: calendarView.applet
        // Each time it opens, the flyout shows this month, straight away
        // (set on closing too, so it is ready before it shows).
        function onExpandedChanged() {
            calendarView.showTodayAtOnce();
        }
    }

    // True while a grid slides to its next page (tests wait for it).
    readonly property bool sliding: monthPager.sliding || yearPager.sliding || decadePager.sliding

    Keys.onPressed: event => {
        if (event.key === Qt.Key_PageUp || event.key === Qt.Key_PageDown) {
            calendarView.page(event.key === Qt.Key_PageUp ? -1 : 1);
            event.accepted = true;
            return;
        }
        if (event.key === Qt.Key_Home) {
            calendarView.resetToToday();
            event.accepted = true;
            return;
        }
        // The arrow keys move the selected day, so only the month view uses them.
        if (calendarView.zoom !== CalendarView.Zoom.Month) {
            return;
        }
        const steps = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -7, [Qt.Key_Down]: 7 };
        if (event.key in steps) {
            const d = new Date(calendarView.selectedDate);
            d.setDate(d.getDate() + steps[event.key]);
            calendarView.selectDate(d);
            event.accepted = true;
        }
    }

    // Text placed by its baseline and, when left-aligned, by its first
    // pixel of ink (as measured), not by Qt's line box.
    component FlyoutText: Text {
        id: flyoutText
        property int baselineY
        property int inkLeft: -1
        y: Math.round(baselineY - baselineOffset)
        x: inkLeft >= 0 ? inkLeft - Math.round(inkMetrics.tightBoundingRect.x) : 0
        textFormat: Text.PlainText
        // Native (FreeType) text, like the rest of Plasma: smoothing and
        // hinting are the user's (System Settings > Text & Fonts).
        renderType: Text.NativeRendering
        font.family: Kirigami.Theme.defaultFont.family
        TextMetrics {
            id: inkMetrics
            font: flyoutText.font
            text: flyoutText.text
        }
    }

    // A 2 px ring around a cell (hovered day or tile, selected day).
    component Ring: Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.width: 2
    }

    // ── Title: zooms out when clicked ──
    FlyoutText {
        id: headerTitle
        objectName: "calendarTitle"
        baselineY: calendarView.titleBaseline
        inkLeft: 24
        font.pixelSize: 15
        text: {
            switch (calendarView.zoom) {
            case CalendarView.Zoom.Year:
                return String(calendarView.displayedYear);
            case CalendarView.Zoom.Decade:
                return calendarView.decadeStart + " - " + (calendarView.decadeStart + 9);
            }
            return Qt.locale().standaloneMonthName(calendarView.displayedMonth, Locale.LongFormat)
                   + " " + calendarView.displayedYear;
        }
        color: titleArea.containsPress ? win10.textMedium
             : titleArea.containsMouse ? win10.text : win10.title

        Accessible.role: titleArea.enabled ? Accessible.Button : Accessible.StaticText
        Accessible.name: text
        Accessible.onPressAction: calendarView.zoomOut()

        MouseArea {
            id: titleArea
            anchors.fill: parent
            anchors.margins: -6
            // The decade is the last level.
            enabled: calendarView.zoom !== CalendarView.Zoom.Decade
            hoverEnabled: true
            onClicked: calendarView.zoomOut()
        }
    }

    // ── Paging chevrons: previous (up) and next (down) ──
    component Chevron: MouseArea {
        id: chevron
        property bool up
        // The glyph's left edge; the button is 32 px square around it.
        property int glyphLeft
        x: glyphLeft - 8
        y: calendarView.chevronTop - 12
        width: 32
        height: 32
        hoverEnabled: true
        Accessible.role: Accessible.Button

        readonly property color glyphColor: containsPress ? win10.textMedium
                                          : containsMouse ? win10.text : win10.chevron
        onGlyphColorChanged: glyph.requestPaint()

        // Windows 10's chevron: two 45° strokes, 16 px wide and 9 px tall.
        Canvas {
            id: glyph
            x: 8
            y: 12
            width: 16
            height: 9
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.strokeStyle = chevron.glyphColor;
                ctx.lineWidth = 1.1;
                ctx.beginPath();
                if (chevron.up) {
                    ctx.moveTo(0.5, 8.5);
                    ctx.lineTo(8, 1);
                    ctx.lineTo(15.5, 8.5);
                } else {
                    ctx.moveTo(0.5, 0.5);
                    ctx.lineTo(8, 8);
                    ctx.lineTo(15.5, 0.5);
                }
                ctx.stroke();
            }
        }
    }

    Chevron {
        up: true
        glyphLeft: 268
        Accessible.name: i18n("Previous")
        Accessible.onPressAction: calendarView.page(-1)
        onClicked: calendarView.page(-1)
    }

    Chevron {
        up: false
        glyphLeft: 316
        Accessible.name: i18n("Next")
        Accessible.onPressAction: calendarView.page(1)
        onClicked: calendarView.page(1)
    }

    // A zoom level's content: the active level is shown at full size, the
    // others are faded out, smaller (finer levels) or larger (coarser ones).
    component ZoomLevel: Item {
        required property int level
        readonly property bool active: calendarView.zoom === level

        anchors.fill: parent
        visible: opacity > 0
        enabled: active
        opacity: active ? 1 : 0
        scale: active ? 1 : (calendarView.zoom > level ? 0.9 : 1.1)

        Behavior on opacity {
            NumberAnimation {
                duration: Kirigami.Units.longDuration
                easing.type: Easing.OutCubic
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Kirigami.Units.longDuration
                easing.type: Easing.OutCubic
            }
        }
    }

    // ── Year and decade: 4 x 4 tiles, placed from the pager's top ──
    component Tiles: Repeater {
        id: tiles
        signal picked(var tile)

        delegate: MouseArea {
            id: tile

            required property var modelData
            required property int index

            x: calendarView.cellLeft + (index % 4) * (calendarView.tileWidth + calendarView.gap)
            y: Math.floor(index / 4) * (calendarView.tileHeight + calendarView.gap)
            width: calendarView.tileWidth
            height: calendarView.tileHeight
            hoverEnabled: true

            Accessible.role: Accessible.Button
            Accessible.name: modelData.text
            Accessible.onPressAction: tiles.picked(modelData)
            onClicked: tiles.picked(modelData)

            // The current month or year: filled, in semibold.
            Rectangle {
                anchors.fill: parent
                visible: tile.modelData.isCurrent
                color: win10.accent
            }
            Ring {
                visible: !tile.modelData.isCurrent && tile.containsMouse
                border.color: win10.hoverRing
            }

            FlyoutText {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                baselineY: calendarView.tileBaseline
                font.pixelSize: 15
                font.weight: tile.modelData.isCurrent ? Font.DemiBold : Font.Normal
                text: tile.modelData.text
                color: tile.modelData.isCurrent ? win10.accentText
                     : tile.modelData.isDimmed ? win10.textDim : win10.text
            }
        }
    }

    // A grid that pages as Windows 10's does: like a list scrolled by
    // whole rows, the new page slides in from below (next) or above
    // (previous) while the old one slides out, under the fixed title and
    // day names. Rows both pages share line up, so it reads as one scroll.
    // The old page shows only where the new one is not (the flyout may be
    // translucent: the new page cannot cover the rows they share).
    component Pager: Item {
        id: pager

        // What the grid shows ({year, month} or {year}), and the rows the
        // grid scrolls by from one key to another.
        property var key
        property var rowsBetween: (from, to) => 0
        required property int rowHeight
        required property Component page
        // Only the level on screen slides; zooming changes it at once.
        property bool active: true

        readonly property bool sliding: slide.running
        property var shownKey
        property bool jump: true

        clip: true

        onKeyChanged: Qt.callLater(sync)
        onActiveChanged: {
            jump = true;
            Qt.callLater(sync);
        }
        Component.onCompleted: sync()

        function sync() {
            const key = pager.key;
            if (JSON.stringify(key) === JSON.stringify(shownKey)) {
                jump = false;
                return;
            }
            slide.complete();
            const rows = shownKey === undefined ? 0 : rowsBetween(shownKey, key);
            const animate = active && !jump && rows !== 0 && Math.abs(rows) <= 12;
            jump = false;
            if (animate) {
                outgoing.pageKey = shownKey;
                outgoingClip.direction = Math.sign(rows);
                outgoingClip.pageY = 0;
                outgoingClip.visible = true;
                incoming.y = rows * rowHeight;
                slideOut.to = -rows * rowHeight;
            }
            incoming.pageKey = key;
            shownKey = key;
            if (animate) {
                slide.restart();
            } else {
                incoming.y = 0;
            }
        }

        // The old page, clipped to the rows the new one does not cover:
        // above it when paging forward (the new page comes from below),
        // below it when paging back.
        Item {
            id: outgoingClip
            property real pageY: 0
            property int direction: 1
            readonly property real pageBottom: pageY + outgoing.height
            visible: false
            clip: true
            width: pager.width
            y: direction > 0 ? pageY : Math.max(pageY, incoming.y + incoming.height)
            height: Math.max(0, direction > 0 ? Math.min(pageBottom, incoming.y) - pageY : pageBottom - y)

            Loader {
                id: outgoing
                property var pageKey
                y: outgoingClip.pageY - outgoingClip.y
                width: pager.width
                enabled: false
                sourceComponent: pager.page
            }
        }

        Loader {
            id: incoming
            property var pageKey
            width: pager.width
            sourceComponent: pager.page
        }

        ParallelAnimation {
            id: slide
            NumberAnimation {
                target: incoming
                property: "y"
                to: 0
                duration: calendarView.slideDuration
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                id: slideOut
                target: outgoingClip
                property: "pageY"
                duration: calendarView.slideDuration
                easing.type: Easing.OutCubic
            }
            onFinished: outgoingClip.visible = false
        }
    }

    readonly property int slideDuration: 300

    // ── Month ──
    ZoomLevel {
        level: CalendarView.Zoom.Month

        Repeater {
            model: 7
            delegate: FlyoutText {
                required property int index
                x: calendarView.cellLeft + index * (calendarView.dayWidth + calendarView.gap)
                width: calendarView.dayWidth
                horizontalAlignment: Text.AlignHCenter
                baselineY: calendarView.dayNameBaseline
                font.pixelSize: 12
                color: win10.text
                // Two letters, as Windows 10 shows them ("Mo", "lu", "po").
                text: Qt.locale().standaloneDayName((calendarView.firstDayOfWeek + index) % 7, Locale.ShortFormat)
                      .replace(/\.$/, "").slice(0, 2)
            }
        }

        Pager {
            id: monthPager
            y: calendarView.dayTop
            width: parent.width
            height: 6 * calendarView.rowStep - calendarView.gap
            rowHeight: calendarView.rowStep
            active: calendarView.zoom === CalendarView.Zoom.Month
            key: ({ year: calendarView.displayedYear, month: calendarView.displayedMonth })
            // The weeks between the two grids' first days.
            rowsBetween: (from, to) => Math.round((Calendar.gridStart(to.year, to.month, calendarView.firstDayOfWeek)
                                                   - Calendar.gridStart(from.year, from.month, calendarView.firstDayOfWeek))
                                                  / (7 * 86400000))
            page: Item {
                id: monthPage
                readonly property var pageKey: parent ? parent.pageKey : undefined
                height: 6 * calendarView.rowStep


                Repeater {
                    model: monthPage.pageKey
                        ? Calendar.generateMonthGrid(monthPage.pageKey.year, monthPage.pageKey.month,
                                                     calendarView.today, calendarView.selectedDate,
                                                     calendarView.firstDayOfWeek)
                        : []

                    delegate: MouseArea {
                        id: day

                        required property var modelData
                        required property int index

                        x: calendarView.cellLeft + (index % 7) * (calendarView.dayWidth + calendarView.gap)
                        y: Math.floor(index / 7) * calendarView.rowStep
                        width: calendarView.dayWidth
                        height: calendarView.dayHeight
                        hoverEnabled: true

                        Accessible.role: Accessible.Button
                        Accessible.name: Qt.locale().toString(modelData.date, Locale.LongFormat)
                            + (modelData.isToday ? i18n(", today") : "")
                            + (modelData.isSelected ? i18n(", selected") : "")
                        Accessible.onPressAction: calendarView.selectDate(modelData.date)
                        onClicked: calendarView.selectDate(modelData.date)

                        // Today: filled; also selected: ring, 2 px gap, fill.
                        Rectangle {
                            anchors.fill: parent
                            visible: day.modelData.isToday
                            color: win10.accent
                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 2
                                visible: day.modelData.isSelected
                                color: win10.accentGap
                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 2
                                    color: win10.accent
                                }
                            }
                        }
                        Ring {
                            visible: !day.modelData.isToday && (day.modelData.isSelected || day.containsMouse)
                            border.color: day.modelData.isSelected ? win10.accent : win10.hoverRing
                        }

                        FlyoutText {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            baselineY: calendarView.dayBaseline
                            font.pixelSize: 15
                            // Today is semibold; a selected day is not.
                            font.weight: day.modelData.isToday ? Font.DemiBold : Font.Normal
                            text: day.modelData.day
                            color: day.modelData.isToday ? win10.accentText
                                 : day.modelData.isCurrentMonth ? win10.text : win10.textDim
                        }
                    }
                }
            }
        }
    }

    // ── Year: a year is three rows of months ──
    ZoomLevel {
        level: CalendarView.Zoom.Year

        Pager {
            id: yearPager
            y: calendarView.tileTop
            width: parent.width
            height: 4 * calendarView.tileStep - calendarView.gap
            rowHeight: calendarView.tileStep
            active: calendarView.zoom === CalendarView.Zoom.Year
            key: ({ year: calendarView.displayedYear })
            rowsBetween: (from, to) => 3 * (to.year - from.year)
            page: Item {
                id: yearPage
                readonly property var pageKey: parent ? parent.pageKey : undefined
                height: 4 * calendarView.tileStep

                Tiles {
                    model: yearPage.pageKey
                        ? Calendar.generateYearGrid(yearPage.pageKey.year, calendarView.today,
                              [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11].map(m => Qt.locale().standaloneMonthName(m, Locale.ShortFormat)))
                        : []
                    onPicked: tile => {
                        calendarView.displayedYear = tile.year;
                        calendarView.displayedMonth = tile.month;
                        calendarView.zoom = CalendarView.Zoom.Month;
                    }
                }
            }
        }
    }

    // ── Decade: a whole page of years ──
    ZoomLevel {
        level: CalendarView.Zoom.Decade

        Pager {
            id: decadePager
            y: calendarView.tileTop
            width: parent.width
            height: 4 * calendarView.tileStep - calendarView.gap
            rowHeight: calendarView.tileStep
            active: calendarView.zoom === CalendarView.Zoom.Decade
            key: ({ year: calendarView.decadeStart })
            rowsBetween: (from, to) => 4 * Math.sign(to.year - from.year)
            page: Item {
                id: decadePage
                readonly property var pageKey: parent ? parent.pageKey : undefined
                height: 4 * calendarView.tileStep

                Tiles {
                    model: decadePage.pageKey
                        ? Calendar.generateDecadeGrid(decadePage.pageKey.year, calendarView.today)
                        : []
                    onPicked: tile => {
                        calendarView.displayedYear = tile.year;
                        calendarView.zoom = CalendarView.Zoom.Year;
                    }
                }
            }
        }
    }

    // The wheel over the grid pages at the current zoom level: one page per
    // wheel notch (120 units of angleDelta). A touchpad sends many small
    // deltas per swipe, so they are added up: a page every notch's worth,
    // not one per event (which skipped a year in a swipe).
    MouseArea {
        x: 0
        y: calendarView.tileTop
        width: parent.width
        height: calendarView.dayTop + 6 * (calendarView.dayHeight + calendarView.gap) - y
        acceptedButtons: Qt.NoButton

        property int scrolled: 0
        onWheel: wheel => {
            const delta = wheel.angleDelta.y;
            // Turning back the other way starts afresh.
            if (delta !== 0 && Math.sign(delta) !== Math.sign(scrolled)) {
                scrolled = 0;
            }
            scrolled += delta;
            while (Math.abs(scrolled) >= 120) {
                calendarView.page(scrolled > 0 ? -1 : 1);
                scrolled -= 120 * Math.sign(scrolled);
            }
            wheel.accepted = true;
        }
    }
}
