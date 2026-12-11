/*
    SPDX-FileCopyrightText: 2026 Windows Modern contributors

    SPDX-License-Identifier: LGPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick

import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris

/**
 * Windows 10's thumbnail toolbar, for a window's media player (MPRIS):
 * Previous, Play or Pause, Next under the preview. Measured in a Windows 10
 * VM at 100% (Groove Music): 27 px square buttons sharing their 1 px
 * borders, the border a quarter darker than the button, lit blue while
 * hovered and a duller blue while pressed, the glyph moved a pixel right
 * and down while pressed, a button the player cannot use dimmed.
 * Windows draws the app's own pictures; these are the icon theme's glyphs.
 */
Row {
    id: toolbar

    // The player (Mpris.PlayerContainer). Typed loosely: see CLAUDE.md on
    // a C++ applet's types.
    property QtObject player: null

    readonly property bool playing: toolbar.player?.playbackStatus === Mpris.PlaybackStatus.Playing

    // Buttons share their borders.
    spacing: -1
    LayoutMirroring.enabled: false

    ThumbButton {
        glyph: "media-skip-backward"
        text: i18nc("@action:button", "Previous")
        enabled: toolbar.player?.canGoPrevious ?? false
        onClicked: toolbar.player.Previous()
    }
    ThumbButton {
        glyph: toolbar.playing ? "media-playback-pause" : "media-playback-start"
        text: toolbar.playing ? i18nc("@action:button", "Pause") : i18nc("@action:button", "Play")
        enabled: (toolbar.playing ? toolbar.player?.canPause : toolbar.player?.canPlay) ?? false
        onClicked: toolbar.playing ? toolbar.player.Pause() : toolbar.player.Play()
    }
    ThumbButton {
        glyph: "media-skip-forward"
        text: i18nc("@action:button", "Next")
        enabled: toolbar.player?.canGoNext ?? false
        onClicked: toolbar.player.Next()
    }

    component ThumbButton: Item {
        id: button

        property string glyph
        property string text
        signal clicked()

        width: 27
        height: 27

        Accessible.role: Accessible.Button
        Accessible.name: button.text
        Accessible.onPressAction: if (button.enabled) button.clicked()

        readonly property bool down: tap.pressed && hover.hovered

        // The button, then its border a quarter darker over it.
        Rectangle {
            anchors.fill: parent
            color: !button.enabled || !hover.hovered ? "transparent"
                 : button.down ? Qt.rgba(79 / 255, 113 / 255, 207 / 255, 0.54)
                 : Qt.rgba(66 / 255, 122 / 255, 1, 0.54)
        }
        Rectangle {
            anchors.fill: parent
            color: "transparent"
            border.width: 1
            border.color: Qt.rgba(0, 0, 0, 0.22)
        }

        Kirigami.Icon {
            // On whole pixels (22 in 27: a half pixel off centre).
            x: Math.floor((parent.width - width) / 2) + (button.down ? 1 : 0)
            y: Math.floor((parent.height - height) / 2) + (button.down ? 1 : 0)
            // The theme's 22 px icon holds Windows' 16 px glyph on its own
            // pixel grid; drawn at 16 it was scaled down and soft.
            width: 22
            height: 22
            source: button.glyph
            isMask: true
            color: Kirigami.Theme.textColor
            opacity: button.enabled ? 1 : 0.2
        }

        HoverHandler {
            id: hover
        }
        TapHandler {
            id: tap
            // Takes the press (the card under it would raise the window)
            // and runs on a release over the button.
            gesturePolicy: TapHandler.ReleaseWithinBounds
            onTapped: button.clicked()
        }
    }
}
