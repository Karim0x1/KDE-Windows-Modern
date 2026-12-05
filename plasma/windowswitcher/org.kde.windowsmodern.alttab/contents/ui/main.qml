/*
    Windows Modern — Alt+Tab window switcher (KWin TabBox layout)

    KWin drives the switcher: it fills model with the windows,
    moves currentIndex on Tab / Shift+Tab, and activates the
    current window when Alt is released. This file only hosts the view in
    a frameless, transparent popup over the screen's work area, where the
    view centres its backdrop above the taskbar like Windows 10's; the
    visuals are SwitcherView.qml.

    SPDX-FileCopyrightText: 2026 Jeysef <jeysef@users.noreply.github.com>
    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.kwin as KWin

KWin.TabBoxSwitcher {
    // Not "tabBox": inside the Instantiator delegate, "tabBox: tabBox" on the
    // view resolves to the view's own property (undefined), not this id.
    id: switcher

    // The screen's area without panels, to centre in; the whole screen
    // if KWin cannot tell.
    function workArea() {
        const g = switcher.screenGeometry;
        try {
            const output = KWin.Workspace.screenAt(Qt.point(g.x + g.width / 2, g.y + g.height / 2));
            const area = KWin.Workspace.clientArea(KWin.Workspace.MaximizeArea, output, KWin.Workspace.currentDesktop);
            if (area.width > 0 && area.height > 0) {
                return area;
            }
        } catch (e) {
            console.warn("Windows Modern Alt+Tab: no work area, centring on the screen:", e);
        }
        return g;
    }

    Instantiator {
        active: switcher.visible
        delegate: PlasmaCore.Dialog {
            id: dialog
            readonly property rect area: switcher.workArea()
            location: PlasmaCore.Types.Floating
            // Windows 10's backdrop is flat: SwitcherView draws it.
            backgroundHints: PlasmaCore.Dialog.NoBackground
            visible: true
            flags: Qt.ToolTip | Qt.X11BypassWindowManagerHint
            // The whole work area, transparent: the view centres its backdrop
            // in it, and the window never moves or resizes while the
            // backdrop animates (a window resized and moved every frame
            // jitters).
            x: dialog.area.x
            y: dialog.area.y

            mainItem: SwitcherView {
                id: view
                width: dialog.area.width
                height: dialog.area.height
                tabBox: switcher
                screenGeometry: switcher.screenGeometry
                closeText: i18nd("kwin", "Close")
                emptyText: i18ndc("kwin", "@info:placeholder no entries in the task switcher", "No open windows")
                focus: true
            }

            onSceneGraphError: () => {
                // Intentionally empty: without a handler QtQuick may qFatal() on a graphics reset.
            }
        }
    }
}
