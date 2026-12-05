/*
    SPDX-FileCopyrightText: 2016 Marco Martin <mart@kde.org>
    SPDX-FileCopyrightText: 2020 Konrad Materka <materka@gmail.com>
    SPDX-FileCopyrightText: 2020 Nate Graham <nate@kde.org>

    SPDX-License-Identifier: LGPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

PlasmaCore.ToolTipArea {
    id: abstractItem

    required property int index
    required property var model
    required property int status
    required property int effectiveStatus

    required property string itemId
    /*required*/ property alias text: label.text

    // subclasses need to bind these tooltip properties
    required mainText
    required subText
    required textFormat

    readonly property alias iconContainer: iconContainer
    readonly property bool inHiddenLayout: effectiveStatus === PlasmaCore.Types.PassiveStatus
    readonly property bool inVisibleLayout: effectiveStatus === PlasmaCore.Types.ActiveStatus

    property bool effectivePressed: false

    // Keep these in sync with HiddenItems.qml
    readonly property int margins: Kirigami.Units.smallSpacing
    readonly property int maxTextLines: 2

    // input agnostic way to trigger the main action
    signal activated(var pos)

    // proxy signals for MouseArea
    signal clicked(var mouse)
    signal pressed(var mouse)
    signal wheel(var wheel)
    signal contextMenu(var mouse)

    PulseAnimation {
        targetItem: iconContainer
        running: (abstractItem.status === PlasmaCore.Types.NeedsAttentionStatus
                || abstractItem.status === PlasmaCore.Types.RequiresAttentionStatus)
            && Kirigami.Units.longDuration > 0
    }

    MouseArea {
        id: mouseArea
        propagateComposedEvents: true
        // This needs to be above applets when it's in the grid hidden area
        // so that it can receive hover events while the mouse is over an applet,
        // but below them on regular systray, so collapsing works
        z: abstractItem.inHiddenLayout ? 1 : 0
        anchors.fill: abstractItem
        hoverEnabled: true
        drag.filterChildren: true
        // Necessary to make the whole delegate area forward all mouse events
        acceptedButtons: Qt.AllButtons
        // Using onPositionChanged instead of onEntered because changing the
        // index in a scrollable view also changes the view position.
        // onEntered will change the index while the items are scrolling,
        // making it harder to scroll.
        onPositionChanged: if (abstractItem.inHiddenLayout) {
            root.hiddenLayout.keyboardActive = false
            root.hiddenLayout.currentIndex = abstractItem.index
        }
        onClicked: mouse => { abstractItem.clicked(mouse) }
        onPressed: mouse => {
            if (abstractItem.inHiddenLayout) {
                root.hiddenLayout.currentIndex = abstractItem.index
            }
            abstractItem.hideImmediately()
            abstractItem.pressed(mouse)
        }
        onPressAndHold: mouse => {
            if (mouse.button === Qt.LeftButton) {
                abstractItem.contextMenu(mouse)
            }
        }
        onWheel: wheel => {
            // Only icons in the panel act on the wheel (scrolling over volume
            // or brightness adjusts it). In the flyout the cards are just
            // content: a touchpad scroll over "Brightness & Color" must not
            // change the brightness. Passing the event on would hand it to
            // the applet's own icon underneath (which does), so it is taken
            // here and scrolls the grid instead.
            if (abstractItem.inHiddenLayout) {
                const view = root.hiddenLayout;
                const dy = wheel.pixelDelta.y !== 0 ? wheel.pixelDelta.y
                                                    : wheel.angleDelta.y / 120 * view.cellHeight / 2;
                const bottom = view.originY + view.contentHeight - view.height;
                view.contentY = Math.max(view.originY, Math.min(view.contentY - dy, bottom));
                wheel.accepted = true;
                return;
            }
            abstractItem.wheel(wheel);
            //Don't accept the event in order to make the scrolling by mouse wheel working
            //for the parent scrollview this icon is in.
            wheel.accepted = false;
        }
    }

    // Pointer over the item, children included: a MouseArea's
    // containsMouse drops over the applet's own MouseArea above it.
    HoverHandler {
        id: hover
    }

    // On the taskbar (Windows 10, measured at 100%): each icon lights a
    // 22 px button, 2 px apart, over the taskbar's whole height, in the
    // clock's colour; lit while hovered and while its flyout is open.
    Rectangle {
        readonly property bool horizontal: !root.vertical
        visible: abstractItem.inVisibleLayout
            && (hover.hovered || abstractItem.flyoutOpen || abstractItem.iconContainer.activeFocus)
        // x and y are never mirrored: the gap stays on the right in both
        // orders, as Windows' buttons are spaced.
        x: horizontal ? 0 : -root.barInsetLeft
        y: horizontal ? -root.barInsetTop : 0
        width: horizontal ? abstractItem.width - root.buttonGap : root.width + root.barInsetLeft + root.barInsetRight
        height: horizontal ? root.height + root.barInsetTop + root.barInsetBottom : abstractItem.height - root.buttonGap
        color: root.litColor
        z: -1
    }

    // Behind the chevron: a 40 px cell, lit 1 px inside it while hovered
    // or chosen with the keyboard.
    Rectangle {
        visible: abstractItem.inHiddenLayout
            && (hover.hovered || (root.hiddenLayout.keyboardActive && root.hiddenLayout.activeFocus
                                  && root.hiddenLayout.currentIndex === abstractItem.index))
        anchors.fill: parent
        anchors.margins: 1
        color: root.overflowHoverColor
        z: -1
    }

    // The applet whose flyout is open, if it is this item's.
    readonly property bool flyoutOpen: systemTrayState.expanded
        && systemTrayState.activeApplet !== null
        && systemTrayState.activeApplet === (abstractItem.applet ?? null)

    ColumnLayout {
        anchors.fill: abstractItem
        // The icon sits in the lit part of a taskbar button (the gap is on
        // the right, whatever the mirroring: a mirrored margin swaps sides).
        anchors.rightMargin: abstractItem.inVisibleLayout && !root.vertical && !root.LayoutMirroring.enabled ? root.buttonGap : 0
        anchors.leftMargin: abstractItem.inVisibleLayout && !root.vertical && root.LayoutMirroring.enabled ? root.buttonGap : 0
        anchors.bottomMargin: abstractItem.inVisibleLayout && root.vertical ? root.buttonGap : 0
        spacing: 0

        FocusScope {
            id: iconContainer

            activeFocusOnTab: !abstractItem.inHiddenLayout
            focus: true // Required in HiddenItemsView so keyboard events can be forwarded to this item
            Accessible.name: abstractItem.text
            Accessible.description: abstractItem.subText
            Accessible.role: Accessible.Button
            Accessible.onPressAction: abstractItem.activated(Plasmoid.popupPosition(iconContainer, iconContainer.width/2, iconContainer.height/2));

            Keys.onPressed: event => {
                switch (event.key) {
                    case Qt.Key_Space:
                    case Qt.Key_Enter:
                    case Qt.Key_Return:
                    case Qt.Key_Select:
                        abstractItem.activated(Qt.point(width/2, height/2));
                        break;
                    case Qt.Key_Menu:
                        abstractItem.contextMenu(null);
                        event.accepted = true;
                        break;
                }
            }

            property alias container: abstractItem
            property alias inVisibleLayout: abstractItem.inVisibleLayout
            // 22 px icons, on the taskbar and behind the chevron (main.qml).
            readonly property int size: abstractItem.inVisibleLayout ? root.itemSize : root.hiddenIconSize

            Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
            implicitWidth: root.vertical && abstractItem.inVisibleLayout ? abstractItem.width : size
            implicitHeight: !root.vertical && abstractItem.inVisibleLayout ? abstractItem.height : size
        }

        // Kept for the accessible name; Windows 10 names hidden icons only
        // in their tooltips.
        PlasmaComponents3.Label {
            id: label
            visible: false
            textFormat: Text.PlainText
        }
    }
}
