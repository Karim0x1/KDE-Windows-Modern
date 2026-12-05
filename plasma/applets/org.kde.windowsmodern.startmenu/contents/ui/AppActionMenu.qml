/*
    SPDX-FileCopyrightText: 2013 Aurélien Gâteau <agateau@kde.org>
    SPDX-FileCopyrightText: 2014-2015 Eike Hein <hein@kde.org>
    SPDX-FileCopyrightText: 2021 Mikel Johnson <mikel5764@gmail.com>
    SPDX-FileCopyrightText: 2021 Noah Davis <noahadvs@gmail.com>

    SPDX-License-Identifier: GPL-2.0-or-later

    Adapted from plasma-desktop/applets/kickoff/contents/ui/ActionMenu.qml.
    Kickoff registers this as a QML singleton; a plain (uncompiled) Plasma
    package cannot, so it is instantiated once in main.qml and shared instead.
*/

import QtQuick
import org.kde.plasma.extras as PlasmaExtras
import "code/tools.js" as Tools

/**
 * Wraps a PlasmaExtras.Menu (a QMenu) that is (re)filled with the Kicker
 * actions of whatever item was right clicked.
 */
Item {
    id: root

    // Filled by openFor(); each entry is a Kickoff/Kicker action object.
    property var actionList: null

    // The PlasmoidItem, used to close the launcher after a successful action.
    property var plasmoid: null

    // Kicker model + row the actions must be triggered on.
    property var triggerModel: null
    property int index: -1

    visible: false

    /**
     * Opens the action menu for one item.
     *
     * @param visualParent item the popup is aligned to
     * @param triggerModel Kicker model that will trigger the action
     * @param index row of the item inside @p triggerModel
     * @param actionList Kicker actions of the item (model.actionList, may be null)
     * @param favoritesModel Kicker favorites model (may be null)
     * @param favoriteId id of the item, for the favorite actions (may be null)
     * @param x horizontal position, relative to @p visualParent (optional)
     * @param y vertical position, relative to @p visualParent (optional)
     * @return true when a menu was shown
     */
    function openFor(visualParent, triggerModel, index, actionList, favoritesModel, favoriteId, x, y) {
        const hasActions = actionList !== null && actionList !== undefined && actionList.length > 0;

        if (!hasActions && !favoriteId) {
            return false;
        }

        // Note: the menu is intentionally not closed before being refilled.
        // Kickoff does the same, and closing a menu that was never opened is
        // not needed here.
        root.actionList = null;
        Tools.fillActionMenu(tr, root, actionList, favoritesModel, favoriteId);

        if (!root.actionList || root.actionList.length === 0) {
            return false;
        }

        root.triggerModel = triggerModel;
        root.index = index;
        menu.visualParent = visualParent;

        if (x !== undefined && y !== undefined) {
            menu.open(x, y);
        } else {
            menu.openRelative();
        }

        return true;
    }

    // i18n() is provided by the Plasma QML environment; fall back to the
    // untranslated string so that the components can also be instantiated
    // outside of plasmashell (tests).
    function tr(message) {
        return typeof i18n === "function" ? i18n(message) : message;
    }

    readonly property PlasmaExtras.Menu menu: PlasmaExtras.Menu {
        id: menu

        visualParent: null
        placement: PlasmaExtras.Menu.BottomPosedLeftAlignedPopup
    }

    Instantiator {
        active: root.actionList !== null
        model: root.actionList
        delegate: menuItemComponent
        onObjectAdded: (index, object) => menu.addMenuItem(object)
        onObjectRemoved: (index, object) => menu.removeMenuItem(object)
    }

    Component {
        id: menuComponent

        PlasmaExtras.Menu {}
    }

    Component {
        id: menuItemComponent

        PlasmaExtras.MenuItem {
            id: menuItem

            required property var modelData

            readonly property PlasmaExtras.Menu subMenu: modelData.subActions ? menuComponent.createObject(this, {
                visualParent: action
            }) : null

            text: modelData.text ?? ""
            enabled: modelData.type !== "title" && (modelData.enabled ?? true)
            separator: modelData.type === "separator"
            section: modelData.type === "title"
            icon: modelData.icon ?? null
            checkable: modelData.checkable ?? false
            checked: modelData.checked ?? false

            readonly property Instantiator __instantiator: Instantiator {
                active: menuItem.subMenu !== null
                model: menuItem.modelData.subActions
                delegate: menuItemComponent
                onObjectAdded: (index, object) => menuItem.subMenu.addMenuItem(object)
                onObjectRemoved: (index, object) => menuItem.subMenu.removeMenuItem(object)
            }

            onClicked: {
                const closeRequested = Tools.triggerAction(root.triggerModel, root.index, modelData.actionId, modelData.actionArgument);

                // Close early (if marked as such) to be more responsive.
                if (closeRequested && root.plasmoid && root.plasmoid.hideOnWindowDeactivate) {
                    root.plasmoid.expanded = false;
                }
            }
        }
    }
}
