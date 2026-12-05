/*
    SPDX-FileCopyrightText: 2012-2016 Eike Hein <hein@kde.org>
    SPDX-FileCopyrightText: 2016 Kai Uwe Broulik <kde@privat.broulik.de>
    SPDX-FileCopyrightText: 2026 Windows Modern contributors

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick

import org.kde.plasma.plasmoid

import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras

import org.kde.taskmanager as TaskManager
import org.kde.plasma.private.mpris as Mpris
import plasma.applet.org.kde.plasma.icontasks as TaskManagerApplet

// Windows Modern: a task's right-click menu drawn as Windows 10's jump
// list (JumpListWindow.qml) instead of a Qt menu, with every entry of
// Plasma's menu. The list section holds the app's places or recent files
// and its own actions; the tasks section, as on Windows 10, ends with the
// app (a new window), pin / unpin and close, with Plasma's own entries
// above them (media controls, More, virtual desktops, activities).
// Submenus open to the side in the same style.
JumpListWindow {
    id: menu

    // Untyped on purpose: after the applet is removed and added again
    // (e.g. switching task managers and back), Plasma reloads our plugin
    // and its Backend type is registered anew, while the engine keeps this
    // file compiled against the first one. A typed property then rejects
    // the new backend ("Could not set initial property backend"), leaves
    // it null and no menu opens until plasmashell restarts.
    required property QtObject backend
    required property Mpris.Mpris2Model mpris2Source
    required property /*QModelIndex*/var modelIndex

    property bool showAllPlaces: false

    // As PlasmaExtras.Menu's, which Task.qml checks (tooltips, the lit
    // button while the menu is open).
    readonly property int status: visible ? PlasmaExtras.Menu.Open : PlasmaExtras.Menu.Closed


    onFinished: close()

    onStatusChanged: {
        if (status === PlasmaExtras.Menu.Closed && opened) {
            Qt.callLater(menu.destroy);
        }
    }
    property bool opened: false

    Component.onCompleted: {
        backend.showAllPlaces.connect(showContextMenuWithAllPlaces);
    }

    Component.onDestruction: {
        if (backend) {
            backend.showAllPlaces.disconnect(showContextMenuWithAllPlaces);
        }
    }

    function showContextMenuWithAllPlaces(): void {
        (visualParent as Task).showContextMenu({showAllPlaces: true});
    }

    function get(modelProp: int): var {
        return tasksModel.data(modelIndex, modelProp);
    }

    function show(): void {
        Plasmoid.contextualActionsAboutToShow();
        sections = buildSections();
        opened = true;
        // Closes for losing focus only once it has had focus: when it
        // replaces another list (right-click on a second button while one
        // is open, seen on a virtual desktop other than the apps'), focus
        // leaves it for a moment as the old list goes, before it is given
        // focus, and it closed 20 ms after opening.
        hideOnWindowDeactivate = false;
        visible = true;
        requestActivate();
    }

    onActiveChanged: {
        if (active) {
            hideOnWindowDeactivate = true;
        }
    }

    // "&Close" → "Close" ("&&" is a literal ampersand).
    function plainText(text: string): string {
        return text.replace(/&&/g, "\u0000").replace(/&/g, "").replace(/\u0000/g, "&");
    }

    function actionRows(actions: var): var {
        const rows = [];
        for (const action of actions) {
            // Separators (no text: QAction.separator is not a QML property) are
            // dropped: Windows 10 jump lists have none.
            if (!action || typeof action === "string" || action.separator || !action.visible
                    || plainText(action.text || "").length === 0) {
                continue;
            }
            // A group of places: its heading, then its places.
            const groupActions = backend.subMenuActions(action);
            if (groupActions.length > 0) {
                rows.push({ header: true, text: plainText(action.text) });
                rows.push(...actionRows(groupActions));
                continue;
            }
            rows.push({
                text: plainText(action.text),
                icon: action.icon,
                enabled: action.enabled,
                checked: action.checkable ? action.checked : undefined,
                trigger: () => action.trigger(),
            });
        }
        return rows;
    }

    function isWindowTask(): bool {
        return !get(TaskManager.AbstractTasksModel.IsLauncher) && !get(TaskManager.AbstractTasksModel.IsStartup);
    }

    function buildSections(): var {
        const launcherUrl = get(TaskManager.AbstractTasksModel.LauncherUrlWithoutIcon);
        const hasLauncher = launcherUrl && launcherUrl.toString() !== "";

        // ── The list: places or recent files, then the app's actions ──
        const listGroups = [];
        if (hasLauncher) {
            const placesActions = backend.placesActions(launcherUrl, showAllPlaces, menu);
            if (placesActions.length > 0) {
                listGroups.push({ title: i18nc("@title:group for section of menu items", "Places"), actions: placesActions });
            } else {
                listGroups.push({ title: i18nc("@title:group for section of menu items", "Recent Files"),
                                  actions: backend.recentDocumentActions(launcherUrl, menu) });
            }
            listGroups.push({ title: i18nc("@title:group for section of menu items", "Actions"),
                              actions: backend.jumpListActions(launcherUrl, menu), isActions: true });
        }
        const listRows = [];
        const filled = listGroups.filter(group => group.actions.filter(a => typeof a !== "string").length > 0);
        for (const group of filled) {
            // C++ can override a section's heading with a string first.
            const actions = group.actions.slice();
            const title = typeof actions[0] === "string" ? actions.shift() : group.title;
            // No "Actions" heading when actions are all the list has.
            if (!group.isActions || filled.length > 1) {
                listRows.push({ header: true, text: title });
            }
            listRows.push(...actionRows(actions));
        }

        // ── The tasks: Plasma's entries, then the app, pin, close ──
        const taskRows = [];
        taskRows.push(...mediaRows(launcherUrl));

        // Both can be hidden in the Behavior settings. Without More, the
        // applet's settings are still reached in the panel's edit mode.
        if (Plasmoid.configuration.jumpListShowMore) {
            taskRows.push({
                text: i18nc("item:inmenu opens submenu", "More"),
                icon: "view-more-symbolic",
                iconMask: true,
                submenu: () => moreSections(),
            });
        }

        if (Plasmoid.configuration.jumpListShowMoveToDesktop && virtualDesktopInfo.numberOfDesktops > 1 && isWindowTask() && get(TaskManager.AbstractTasksModel.IsVirtualDesktopsChangeable)) {
            taskRows.push({
                text: plainText(i18nc("action:inmenu", "Move to &Desktop")),
                icon: "virtual-desktops",
                submenu: () => desktopSections(),
            });
        }
        if (activityInfo.numberOfRunningActivities > 1 && isWindowTask()) {
            taskRows.push({
                text: plainText(i18nc("action:inmenu", "Show in &Activities")),
                icon: "activities",
                submenu: () => activitySections(),
            });
        }

        // The app itself, as on Windows 10: starts it when only pinned,
        // opens another window of it when running (Plasma's "Open New
        // Window", which Plasma hides when the app lists its own).
        const isLauncher = get(TaskManager.AbstractTasksModel.IsLauncher) === true;
        if (!get(TaskManager.AbstractTasksModel.IsStartup) && (isLauncher || hasLauncher
                || get(TaskManager.AbstractTasksModel.CanLaunchNewInstance))) {
            taskRows.push({
                text: get(TaskManager.AbstractTasksModel.AppName) || get(Qt.DisplayRole)
                      || i18nc("action:inmenu", "Open New Window"),
                icon: get(Qt.DecorationRole),
                trigger: () => isLauncher ? tasksModel.requestActivate(menu.modelIndex)
                                          : tasksModel.requestNewInstance(menu.modelIndex),
            });
        }

        taskRows.push(...pinRows(hasLauncher));

        if (isWindowTask()) {
            taskRows.push({
                text: plainText(get(TaskManager.AbstractTasksModel.IsGroupParent) ? i18nc("@action:inmenu", "&Close All") : i18nc("@action:inmenu", "&Close")),
                icon: "window-close",
                iconMask: true,
                enabled: get(TaskManager.AbstractTasksModel.IsClosable),
                trigger: () => {
                    if (tasks.groupDialog !== null && tasks.groupDialog.visualParent === menu.visualParent) {
                        tasks.groupDialog.visible = false;
                    }
                    tasksModel.requestClose(menu.modelIndex);
                },
            });
        }

        return [{ style: "list", rows: listRows }, { style: "tasks", rows: taskRows }];
    }

    function mediaRows(launcherUrl: var): var {
        const rows = [];
        const task = menu.visualParent as Task;
        const playerData = mpris2Source.playerForLauncherUrl(launcherUrl, get(TaskManager.AbstractTasksModel.AppPid));
        const windows = get(TaskManager.AbstractTasksModel.WinIdList);
        if (playerData && playerData.canControl && !(windows !== undefined && windows.length > 1)) {
            const playing = playerData.playbackStatus === Mpris.PlaybackStatus.Playing;
            rows.push({
                text: i18nc("Play previous track", "Previous Track"),
                icon: "media-skip-backward",
                enabled: playerData.canGoPrevious,
                trigger: () => playerData.Previous(),
            });
            rows.push({
                // Pause while playing (when it can), Play otherwise.
                text: playing && playerData.canPause ? i18nc("Pause playback", "Pause") : i18nc("Start playback", "Play"),
                icon: playing && playerData.canPause ? "media-playback-pause" : "media-playback-start",
                enabled: playing ? playerData.canPause : playerData.canPlay,
                trigger: () => playing ? playerData.Pause() : playerData.Play(),
            });
            rows.push({
                text: i18nc("Play next track", "Next Track"),
                icon: "media-skip-forward",
                enabled: playerData.canGoNext,
                trigger: () => playerData.Next(),
            });
            rows.push({
                text: i18nc("Stop playback", "Stop"),
                icon: "media-playback-stop",
                enabled: playerData.canStop,
                trigger: () => playerData.Stop(),
            });
            // No window to close, but the player can quit through MPRIS.
            if (!isWindowTask() && playerData.canQuit) {
                rows.push({
                    text: i18nc("Quit media player app", "Quit"),
                    icon: "application-exit",
                    trigger: () => playerData.Quit(),
                });
            }
            // A launcher whose player has no window: bring it back.
            if (get(TaskManager.AbstractTasksModel.IsLauncher) && !get(TaskManager.AbstractTasksModel.CanLaunchNewInstance) && playerData.canRaise) {
                rows.push({
                    text: i18nc("Open or bring to the front window of media player app", "Restore"),
                    icon: playerData.iconName,
                    trigger: () => playerData.Raise(),
                });
            }
        }
        // Mute whenever the app has a stream, playing or not.
        if (task && task.hasAudioStream) {
            rows.push({
                text: i18nc("@option:check inmenu, no separate unmute action", "Mute"),
                icon: "audio-volume-muted" + (Application.layoutDirection === Qt.RightToLeft ? "-rtl" : ""),
                checked: task.muted,
                trigger: () => task.toggleMuted(),
            });
        }
        return rows;
    }

    function pinRows(hasLauncher: bool): var {
        if (get(TaskManager.AbstractTasksModel.IsStartup) === true || Plasmoid.immutability === PlasmaCore.Types.SystemImmutable) {
            return [];
        }
        // Several activities: pin per activity, in a submenu.
        if (activityInfo.numberOfRunningActivities >= 2) {
            return [{
                text: plainText(i18nc("action:inmenu", "&Pin to Task Manager")),
                icon: "window-pin",
                iconMask: true,
                submenu: () => pinActivitySections(),
            }];
        }
        const belongsToCurrentActivity = hasLauncher && tasksModel.launcherActivities(get(TaskManager.AbstractTasksModel.LauncherUrlWithoutIcon))
            .some(activity => activity === activityInfo.currentActivity || activity === activityInfo.nullUuid);
        if (!get(TaskManager.AbstractTasksModel.IsLauncher) && !belongsToCurrentActivity) {
            return [{
                text: plainText(i18nc("action:inmenu", "&Pin to Task Manager")),
                icon: "window-pin",
                iconMask: true,
                enabled: hasLauncher,
                trigger: () => tasksModel.requestAddLauncher(get(TaskManager.AbstractTasksModel.LauncherUrl)),
            }];
        }
        return [{
            text: i18nc("action:inmenu", "Unpin from Task Manager"),
            icon: "window-unpin",
            iconMask: true,
            trigger: () => tasksModel.requestRemoveLauncher(get(TaskManager.AbstractTasksModel.LauncherUrlWithoutIcon)),
        }];
    }

    function moreSections(): var {
        const window = [];
        if (isWindowTask()) {
            window.push(
                { text: plainText(i18nc("action:inmenu", "&Move")), icon: "transform-move",
                  enabled: get(TaskManager.AbstractTasksModel.IsMovable), trigger: () => tasksModel.requestMove(menu.modelIndex) },
                { text: plainText(i18nc("action:inmenu", "Re&size")), icon: "transform-scale",
                  enabled: get(TaskManager.AbstractTasksModel.IsResizable), trigger: () => tasksModel.requestResize(menu.modelIndex) },
                { text: plainText(i18nc("action:inmenu", "Ma&ximize")), checked: get(TaskManager.AbstractTasksModel.IsMaximized) === true,
                  enabled: get(TaskManager.AbstractTasksModel.IsMaximizable), trigger: () => tasksModel.requestToggleMaximized(menu.modelIndex) },
                { text: plainText(i18nc("action:inmenu", "Mi&nimize")), checked: get(TaskManager.AbstractTasksModel.IsMinimized) === true,
                  enabled: get(TaskManager.AbstractTasksModel.IsMinimizable), trigger: () => tasksModel.requestToggleMinimized(menu.modelIndex) },
                { text: plainText(i18nc("action:inmenu", "Keep &Above Others")), checked: get(TaskManager.AbstractTasksModel.IsKeepAbove) === true,
                  trigger: () => tasksModel.requestToggleKeepAbove(menu.modelIndex) },
                { text: plainText(i18nc("action:inmenu", "Keep &Below Others")), checked: get(TaskManager.AbstractTasksModel.IsKeepBelow) === true,
                  trigger: () => tasksModel.requestToggleKeepBelow(menu.modelIndex) },
                { text: plainText(i18nc("action:inmenu", "&Fullscreen")), checked: get(TaskManager.AbstractTasksModel.IsFullScreen) === true,
                  enabled: get(TaskManager.AbstractTasksModel.IsFullScreenable), trigger: () => tasksModel.requestToggleFullScreen(menu.modelIndex) },
                { text: plainText(i18nc("@action:inmenu", "&No Titlebar and Frame")), checked: get(TaskManager.AbstractTasksModel.HasNoBorder) === true,
                  enabled: get(TaskManager.AbstractTasksModel.CanSetNoBoder), trigger: () => tasksModel.requestToggleNoBorder(menu.modelIndex) });
            if (Qt.platform.pluginName === "wayland") {
                window.push({ text: plainText(i18nc("@action:inmenu", "&Hide from Screencast")),
                              checked: get(TaskManager.AbstractTasksModel.IsExcludedFromCapture) === true,
                              trigger: () => tasksModel.requestToggleExcludeFromCapture(menu.modelIndex) });
            }
        }
        const grouping = [];
        if (Plasmoid.configuration.groupingStrategy !== 0 && get(TaskManager.AbstractTasksModel.IsWindow)) {
            grouping.push({ text: i18nc("@option:check inmenu", "Allow this program to be grouped"),
                            checked: get(TaskManager.AbstractTasksModel.IsGroupable) === true,
                            trigger: () => tasksModel.requestToggleGrouping(menu.modelIndex) });
        }
        // The applet's and the panel's own entries (Configure…, Edit Mode).
        const plasma = [];
        for (const action of [Plasmoid.internalAction("configure"), Plasmoid.containment.internalAction("configure")]) {
            if (action && action.visible) {
                plasma.push({ text: plainText(action.text), icon: action.icon, enabled: action.enabled,
                              trigger: () => action.trigger() });
            }
        }
        return [window, grouping, plasma].map(rows => ({ style: "list", rows }));
    }

    function desktopSections(): var {
        const forEachChild = callback => TaskManagerApplet.TaskTools.foreachChildTask(callback, menu.modelIndex, tasksModel);
        let notOnCurrent = false;
        forEachChild(childIndex => {
            const screenGeometry = tasksModel.data(childIndex, TaskManager.AbstractTasksModel.ScreenGeometry);
            const current = virtualDesktopInfo.currentDesktopByScreenGeometry(screenGeometry);
            notOnCurrent = notOnCurrent || tasksModel.data(childIndex, TaskManager.AbstractTasksModel.VirtualDesktops).indexOf(current) === -1;
        });
        const top = [
            { text: plainText(i18nc("action:inmenu", "Move &To Current Desktop")), enabled: notOnCurrent,
              trigger: () => forEachChild(childIndex => tasksModel.requestVirtualDesktops(childIndex,
                  [virtualDesktopInfo.currentDesktopByScreenGeometry(tasksModel.data(childIndex, TaskManager.AbstractTasksModel.ScreenGeometry))])) },
            { text: plainText(i18nc("action:inmenu", "&All Desktops")), checked: get(TaskManager.AbstractTasksModel.IsOnAllVirtualDesktops) === true,
              trigger: () => tasksModel.requestVirtualDesktops(menu.modelIndex, []) },
        ];
        const desktops = virtualDesktopInfo.desktopNames.map((name, i) => ({
            text: name,
            checked: get(TaskManager.AbstractTasksModel.VirtualDesktops).indexOf(virtualDesktopInfo.desktopIds[i]) > -1,
            trigger: () => tasksModel.requestVirtualDesktops(menu.modelIndex, [virtualDesktopInfo.desktopIds[i]]),
        }));
        const add = [{ text: plainText(i18nc("action:inmenu", "&New Desktop")), icon: "list-add",
                       trigger: () => tasksModel.requestNewVirtualDesktop(menu.modelIndex) }];
        return [top, desktops, add].map(rows => ({ style: "list", rows }));
    }

    function activitySections(): var {
        const onActivities = get(TaskManager.AbstractTasksModel.Activities);
        const running = activityInfo.runningActivities();
        const top = [
            { text: i18nc("action:inmenu", "Add To Current Activity"),
              enabled: onActivities.length > 0 && onActivities.indexOf(activityInfo.currentActivity) < 0,
              trigger: () => tasksModel.requestActivities(menu.modelIndex, onActivities.concat(activityInfo.currentActivity)) },
            // Checked: on all activities; unchecking keeps it on this one.
            { text: i18nc("action:inmenu", "All Activities"), checked: onActivities.length === 0,
              trigger: () => tasksModel.requestActivities(menu.modelIndex,
                  onActivities.length === 0 ? [activityInfo.currentActivity] : []) },
        ];
        const toggles = running.map(id => ({
            text: activityInfo.activityName(id),
            icon: activityInfo.activityIcon(id),
            checked: onActivities.indexOf(id) >= 0,
            trigger: () => {
                const list = onActivities.slice();
                const index = list.indexOf(id);
                if (index < 0) {
                    list.push(id);
                } else {
                    list.splice(index, 1);
                }
                tasksModel.requestActivities(menu.modelIndex, list);
            },
        }));
        // No "Move to" the single activity the task is already on.
        const moves = running
            .filter(id => !(onActivities.length === 1 && onActivities[0] === id))
            .map(id => ({
                text: i18nc("action:inmenu", "Move to %1", activityInfo.activityName(id)),
                icon: activityInfo.activityIcon(id),
                trigger: () => tasksModel.requestActivities(menu.modelIndex, [id]),
            }));
        return [top, toggles, moves].map(rows => ({ style: "list", rows }));
    }

    function pinActivitySections(): var {
        const url = get(TaskManager.AbstractTasksModel.LauncherUrlWithoutIcon);
        const activities = tasksModel.launcherActivities(url);
        const toggle = (id, title, icon) => {
            const pinned = activities.some(activity => activity === id);
            return {
                text: title,
                icon,
                checked: pinned,
                trigger: () => pinned ? tasksModel.requestRemoveLauncherFromActivity(url, id)
                                      : tasksModel.requestAddLauncherToActivity(url, id),
            };
        };
        const top = [
            toggle(activityInfo.nullUuid, i18nc("action:inmenu", "On All Activities"), ""),
            toggle(activityInfo.currentActivity, i18nc("action:inmenu", "On The Current Activity"),
                   activityInfo.activityIcon(activityInfo.currentActivity)),
        ];
        const each = activityInfo.runningActivities()
            .map(id => toggle(id, activityInfo.activityName(id), activityInfo.activityIcon(id)));
        return [top, each].map(rows => ({ style: "list", rows }));
    }
}
