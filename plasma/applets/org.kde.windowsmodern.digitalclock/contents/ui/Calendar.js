/*
    SPDX-FileCopyrightText: 2026 Jeysef

    SPDX-License-Identifier: GPL-2.0-or-later
*/

function daysInMonth(year, month) {
    // month is 0-based (0 = January)
    return new Date(year, month + 1, 0).getDate();
}

function gridStart(year, month, firstDayOfWeek) {
    // The first day shown in a month's 6-week grid.
    let daysFromPreviousMonth = new Date(year, month, 1).getDay() - firstDayOfWeek;
    if (daysFromPreviousMonth < 0) {
        daysFromPreviousMonth += 7;
    }
    return new Date(year, month, 1 - daysFromPreviousMonth);
}

function generateMonthGrid(year, month, today, selectedDate, firstDayOfWeek) {
    // Generate a 7x6 (42 day) grid for a month view, similar to upstream MonthView.
    // year/month are for the month being displayed (month is 0-based).
    // today and selectedDate are JS Date objects.
    // firstDayOfWeek: 0 = Sunday, 1 = Monday, etc.

    const daysInDisplayedMonth = daysInMonth(year, month);
    const firstDayOfMonth = new Date(year, month, 1);
    const startDayOfWeek = firstDayOfMonth.getDay(); // 0 = Sunday

    // Determine how many days from the previous month to show
    let daysFromPreviousMonth = startDayOfWeek - firstDayOfWeek;
    if (daysFromPreviousMonth < 0) {
        daysFromPreviousMonth += 7;
    }

    const gridStartDate = new Date(year, month, 1 - daysFromPreviousMonth);

    const result = [];
    for (let i = 0; i < 42; i++) {
        const date = new Date(gridStartDate);
        date.setDate(gridStartDate.getDate() + i);

        const isCurrentMonth = date.getMonth() === month && date.getFullYear() === year;
        const isToday = today !== undefined && today !== null
            && date.getFullYear() === today.getFullYear()
            && date.getMonth() === today.getMonth()
            && date.getDate() === today.getDate();
        const isSelected = selectedDate !== undefined && selectedDate !== null
            && date.getFullYear() === selectedDate.getFullYear()
            && date.getMonth() === selectedDate.getMonth()
            && date.getDate() === selectedDate.getDate();

        result.push({
            year: date.getFullYear(),
            month: date.getMonth(),
            day: date.getDate(),
            date: date,
            isCurrentMonth: isCurrentMonth,
            isToday: isToday,
            isSelected: isSelected,
        });
    }

    return result;
}

function generateYearGrid(year, today, monthNames) {
    // The year view's 16 tiles: the 12 months of the year, then the first
    // four months of the next year (dimmed), as on Windows 10. monthNames
    // holds 12 names.
    const result = [];
    for (let i = 0; i < 16; i++) {
        const tileYear = year + Math.floor(i / 12);
        const month = i % 12;
        result.push({
            year: tileYear,
            month: month,
            text: monthNames[month],
            isCurrent: tileYear === today.getFullYear() && month === today.getMonth(),
            isDimmed: tileYear !== year,
        });
    }
    return result;
}

function generateDecadeGrid(year, today) {
    // The decade view's 16 tiles, as on Windows 10: the decade containing
    // year, the two years before it and the four after it (dimmed).
    const decadeStart = Math.floor(year / 10) * 10;
    const result = [];
    for (let i = 0; i < 16; i++) {
        const tileYear = decadeStart - 2 + i;
        result.push({
            year: tileYear,
            text: String(tileYear),
            isCurrent: tileYear === today.getFullYear(),
            isDimmed: tileYear < decadeStart || tileYear > decadeStart + 9,
        });
    }
    return result;
}
