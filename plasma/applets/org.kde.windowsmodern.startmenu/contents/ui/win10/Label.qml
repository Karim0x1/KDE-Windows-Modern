/*
    SPDX-FileCopyrightText: 2026 Windows Modern contributors

    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick

import org.kde.kirigami as Kirigami

// Segoe UI as Windows 10's Start draws it: 12 px, fully hinted native
// text (sharp at any scale; docs/STYLE.md "Soft text").
Text {
    textFormat: Text.PlainText
    renderType: Text.NativeRendering
    font.family: Kirigami.Theme.defaultFont.family
    font.hintingPreference: Font.PreferFullHinting
    font.pixelSize: 12
    elide: Text.ElideRight
    maximumLineCount: 1
}
