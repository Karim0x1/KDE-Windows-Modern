/*
    SPDX-FileCopyrightText: 2013 Aurélien Gâteau <agateau@kde.org>
    SPDX-FileCopyrightText: 2013-2015 Eike Hein <hein@kde.org>
    SPDX-FileCopyrightText: 2017 Ivan Cukic <ivan.cukic@kde.org>

    SPDX-License-Identifier: GPL-2.0-or-later

    Adapted from plasma-desktop/applets/kicker/code/tools.js and
    plasma-desktop/applets/kickoff/contents/ui/code/tools.js so that the action
    menu can be handled by a regular (non singleton) item.
*/

.pragma library

/**
 * Fills @p actionMenu.actionList with the Kicker actions of an entry, with the
 * "Add to Favorites" / "Remove from Favorites" action(s) inserted at the same
 * place Kickoff and Kicker put them (right before the "Add to ..." launcher
 * actions).
 *
 * @param i18n the QML global i18n() function; a `.pragma library` file has no
 *        access to the QML context, so it has to be passed in by the caller.
 */
function fillActionMenu(i18n, actionMenu, actionList, favoriteModel, favoriteId) {
    const favoriteActions = createFavoriteActions(i18n, favoriteModel, favoriteId);

    if (favoriteActions) {
        if (actionList && actionList.length > 0) {
            const actionListCopy = Array.from(actionList);
            // Insert the favorite action(s) before the "Add to" actions
            // ("addLauncherActions" in libkicker), or at the end with a
            // separator when there is none.
            const firstAddToActionIndex = actionListCopy.findIndex((action) => ["addToDesktop", "addToTaskManager", "addToPanel"].includes(action?.actionId));

            if (firstAddToActionIndex >= 0) {
                actionListCopy.splice(firstAddToActionIndex, 0, ...favoriteActions);
            } else {
                actionListCopy.push({
                    type: "separator"
                }, ...favoriteActions);
            }

            actionList = actionListCopy;
        } else {
            actionList = favoriteActions;
        }
    }

    actionMenu.actionList = actionList ?? [];
}

/**
 * Returns the "Add to Favorites" / "Remove from Favorites" action for
 * @p favoriteId, or the "Show in Favorites" activity submenu when the model is
 * activity aware. Returns null when there is nothing to offer.
 */
function createFavoriteActions(i18n, favoriteModel, favoriteId) {
    if (!favoriteModel || !favoriteModel.enabled || !favoriteId) {
        return null;
    }

    if (favoriteModel.activities === undefined || favoriteModel.activities.activities.length <= 1) {
        const action = {};

        if (favoriteModel.isFavorite(favoriteId)) {
            action.text = i18n("Remove from Favorites");
            action.icon = "bookmark-remove";
            action.actionId = "_kicker_favorite_remove";
        } else if (favoriteModel.maxFavorites === -1 || favoriteModel.count < favoriteModel.maxFavorites) {
            action.text = i18n("Add to Favorites");
            action.icon = "bookmark-new";
            action.actionId = "_kicker_favorite_add";
        } else {
            return null;
        }

        action.actionArgument = {
            favoriteModel,
            favoriteId
        };

        return [action];
    }

    const actions = [];
    const linkedActivities = favoriteModel.linkedActivitiesFor(favoriteId);
    const activities = favoriteModel.activities.activities;
    const linkedToAllActivities = linkedActivities.includes(":global");

    actions.push({
        text: i18n("On All Activities"),
        checkable: true,
        actionId: linkedToAllActivities ? "_kicker_favorite_remove_from_activity" : "_kicker_favorite_set_to_activity",
        checked: linkedToAllActivities,
        actionArgument: {
            favoriteModel,
            favoriteId,
            favoriteActivity: ""
        }
    });

    const addActivityItem = (activityId, activityName) => {
        const linkedToThisActivity = linkedActivities.includes(activityId);

        actions.push({
            text: activityName,
            checkable: true,
            checked: linkedToThisActivity && !linkedToAllActivities,
            actionId:
                // If we are on all activities, and the user clicks just one
                // specific activity, unlink from everything else
                linkedToAllActivities ? "_kicker_favorite_set_to_activity" :

                // If we are linked to the current activity, just unlink from
                // that single one
                linkedToThisActivity ? "_kicker_favorite_remove_from_activity" :

                // Otherwise, link to this activity, but do not unlink from
                // other ones
                "_kicker_favorite_add_to_activity",
            actionArgument: {
                favoriteModel,
                favoriteId,
                favoriteActivity: activityId
            }
        });
    };

    addActivityItem(favoriteModel.activities.currentActivity, i18n("On the Current Activity"));

    actions.push({
        type: "separator",
        actionId: "_kicker_favorite_separator"
    });

    activities.forEach((activityId) => {
        addActivityItem(activityId, favoriteModel.activityNameForId(activityId));
    });

    return [{
        text: i18n("Show in Favorites"),
        icon: "favorite",
        subActions: actions
    }];
}

/**
 * Triggers an action on @p model. Favorite actions are handled here, everything
 * else is forwarded to the Kicker model.
 *
 * @return true when the caller should close the launcher.
 */
function triggerAction(model, index, actionId, actionArgument) {
    if (!model) {
        return false;
    }

    if (String(actionId).startsWith("_kicker_favorite_")) {
        handleFavoriteAction(actionId, actionArgument);
        return false;
    }

    return model.trigger(index, actionId, actionArgument) === true;
}

function handleFavoriteAction(actionId, actionArgument) {
    const favoriteId = actionArgument?.favoriteId;
    const favoriteModel = actionArgument?.favoriteModel;

    if (!favoriteModel || !favoriteId) {
        return;
    }

    switch (actionId) {
    case "_kicker_favorite_remove":
        favoriteModel.removeFavorite(favoriteId);
        break;
    case "_kicker_favorite_add":
        favoriteModel.addFavorite(favoriteId);
        break;
    case "_kicker_favorite_remove_from_activity":
        favoriteModel.removeFavoriteFrom(favoriteId, actionArgument.favoriteActivity);
        break;
    case "_kicker_favorite_add_to_activity":
        favoriteModel.addFavoriteTo(favoriteId, actionArgument.favoriteActivity);
        break;
    case "_kicker_favorite_set_to_activity":
        favoriteModel.setFavoriteOn(favoriteId, actionArgument.favoriteActivity);
        break;
    default:
        break;
    }
}
