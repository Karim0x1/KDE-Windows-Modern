/*
    SPDX-FileCopyrightText: 2024 Karim

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick

/**
 * Search state of the launcher.
 *
 * Two things are tracked separately:
 * - `active`: the user is in search mode (typing anywhere in the launcher, or
 *   Ctrl+F);
 * - the query itself, which lives in the search field.
 *
 * `barVisible` is the invariant the UI relies on: as soon as there is a query,
 * the search bar must be visible - even when the query was typed, pasted or set
 * by the runner model while the field was hidden. Without it, a hidden but
 * focused text field could keep filling a query while the bar stays invisible.
 */
QtObject {
    id: root

    // The PlasmaExtras.SearchField. Typed as var on purpose: declaring it as
    // Item makes qmllint complain about the TextField members used here.
    property var searchField: null

    // Whether the user is in search mode.
    property bool active: false

    readonly property bool hasQuery: root.searchField !== null && root.searchField.text.length > 0
    readonly property bool barVisible: root.active || root.hasQuery

    /**
     * Enters search mode, optionally with an initial query, and gives the
     * focus to the search field.
     */
    function start(initialText) {
        root.active = true;

        if (root.searchField === null) {
            return;
        }

        if (initialText !== undefined) {
            root.searchField.text = initialText;
        }

        root.searchField.forceActiveFocus(Qt.ShortcutFocusReason);
    }

    /**
     * Pastes the clipboard into the search field, entering search mode first.
     *
     * The field does not have the focus when the launcher was just opened (with the
     * pointer, or with the keyboard shortcut): Ctrl+V therefore had nothing to paste
     * into, and the launcher ignored it. Text already typed is kept.
     */
    function paste() {
        if (root.searchField === null) {
            return;
        }

        if (!root.active) {
            root.start();
        }

        root.searchField.forceActiveFocus(Qt.ShortcutFocusReason);
        root.searchField.paste();
    }

    /**
     * Leaves search mode: clears the query and releases the focus of the field,
     * so that a hidden field cannot swallow the following keystrokes.
     */
    function clear() {
        if (root.searchField !== null) {
            root.searchField.clear();
            root.searchField.focus = false;
        }

        root.active = false;
    }

    /**
     * Keeps the state in sync when the query changes without going through
     * start(): pasted text, the query updated by the runner model, or a
     * keystroke that reached a field which was still focused.
     */
    function noteQueryChanged() {
        if (root.hasQuery && !root.active) {
            root.active = true;
        }
    }
}
