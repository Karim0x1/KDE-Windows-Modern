/*
    Show desktop as on Windows 10: the first click minimizes every window
    on screen, the next click restores exactly those windows. Once any
    window is back on screen (restored from the taskbar, or newly opened),
    the next click minimizes again, and only what it minimized comes back.

    This is not KWin's show-desktop mode (Plasma's own "Peek at Desktop"):
    there the windows are only hidden, and activating any of them brings
    them all back.

    The state is read from the windows themselves, not tracked from focus
    changes: while windows are minimized one by one, KWin activates the
    next one, which an earlier focus-based controller took as "the user
    picked a window", so its second click restored nothing.

    SPDX-FileCopyrightText: 2015 Sebastian Kügler <sebas@kde.org>
    SPDX-FileCopyrightText: 2016 Anthony Fieroni <bvbfan@abv.bg>
    SPDX-FileCopyrightText: 2018 David Edmundson <davidedmundson@kde.org>
    SPDX-FileCopyrightText: 2022 ivan (@ratijas) tkachenko <me@ratijas.tk>
    SPDX-FileCopyrightText: 2026 Windows Modern contributors

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQml

import org.kde.taskmanager as TaskManager

QtObject {
    id: controller

    readonly property TaskManager.VirtualDesktopInfo virtualDesktopInfo: TaskManager.VirtualDesktopInfo {}
    readonly property TaskManager.ActivityInfo activityInfo: TaskManager.ActivityInfo {}

    // The windows of the current desktop and activity, on every screen
    // (Windows 10 minimizes all monitors), most recently used first.
    readonly property TaskManager.TasksModel tasksModel: TaskManager.TasksModel {
        sortMode: TaskManager.TasksModel.SortLastActivated
        groupMode: TaskManager.TasksModel.GroupDisabled
        filterByVirtualDesktop: true
        filterByActivity: true
        filterByScreen: false
        virtualDesktop: controller.virtualDesktopInfo.currentDesktop
        activity: controller.activityInfo.currentActivity
    }

    // Per desktop and activity: { windows: [persistent indexes, most
    // recent first], active: the window that had focus, or null }.
    property var minimized: ({})

    readonly property string stateKey: activityInfo.currentActivity + "_" + virtualDesktopInfo.currentDesktop

    function isMinimized(index) {
        return tasksModel.data(index, TaskManager.AbstractTasksModel.IsMinimized) === true;
    }

    function visibleWindows() {
        const windows = [];
        for (let row = 0; row < tasksModel.count; row++) {
            const index = tasksModel.makeModelIndex(row);
            if (!isMinimized(index)) {
                windows.push(tasksModel.makePersistentModelIndex(row));
            }
        }
        return windows;
    }

    function minimizeAll(windows) {
        const active = tasksModel.activeTask.valid
            ? tasksModel.makePersistentModelIndex(tasksModel.activeTask.row) : null;
        for (const window of windows) {
            tasksModel.requestToggleMinimized(window);
        }
        minimized[stateKey] = { windows: windows, active: active };
    }

    function restore(saved) {
        // Least recently used first, so the stacking order comes back too.
        for (let i = saved.windows.length - 1; i >= 0; i--) {
            const window = saved.windows[i];
            if (window.valid && isMinimized(window)) {
                tasksModel.requestToggleMinimized(window);
            }
        }
        if (saved.active && saved.active.valid) {
            tasksModel.requestActivate(saved.active);
        }
    }

    function toggle() {
        const windows = visibleWindows();
        if (windows.length > 0) {
            minimizeAll(windows);
            return;
        }
        // Nothing on screen: bring back what the last click minimized here.
        const saved = minimized[stateKey];
        delete minimized[stateKey];
        if (saved) {
            restore(saved);
        }
    }
}
