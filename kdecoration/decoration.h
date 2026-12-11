/*
 * SPDX-FileCopyrightText: 2026 Windows Modern contributors
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
#pragma once

#include <KDecoration3/Decoration>

#include <QColor>
#include <QVariant>

namespace KDecoration3
{
class DecorationButtonGroup;
}

namespace WindowsModern
{
/*
 * One window's frame: Windows 10's title bar, 1 px border and shadow.
 * KWin creates one per decorated window through the plugin factory
 * (decoration.cpp), calls init() once, then paint() whenever the frame
 * needs drawing. See decoration.cpp for the frame's layout.
 */
class Decoration : public KDecoration3::Decoration
{
    Q_OBJECT

public:
    explicit Decoration(QObject *parent = nullptr, const QVariantList &args = QVariantList());

    // Creates the button groups and follows the window and the settings.
    bool init() override;
    // Border, caption and title; the buttons paint themselves (button.cpp).
    void paint(QPainter *painter, const QRectF &repaintArea) override;

    // Maximized both ways: no border, no shadow, a 22 px caption.
    bool isMaximized() const;
    // Whether the borders KWin shows are the maximized ones. Borders are
    // double-buffered: KWin applies new ones only once the app has drawn
    // itself at its new size, while isMaximized() changes at once. Painting
    // and the buttons follow the borders, or a maximizing window shows the
    // 22 px caption in its old 30 px top border, the rest see-through.
    bool showsMaximized() const;

    // The window's own colours: the title bar follows the colour scheme an
    // app chose for its window (or a window rule's), like stock Breeze.
    QColor captionColour() const;
    QColor textColour() const;
    QColor glyphColour() const;
    // The colour lit buttons mix into the caption (the active glyph colour).
    QColor litColour() const;
    // Lighter glyphs than caption: Windows 10's dark title bar.
    bool isDark() const;

    // A length in logical px moved onto the device's pixel grid for the
    // scale KWin is about to draw the window at (fractional scaling): 29 px
    // at 175% is 50.75 device px, drawn as 51.
    qreal snapped(qreal length) const;
    // The border's width: one device pixel at any scale.
    qreal borderWidth() const;

private:
    // Borders, resize area and title bar for the window's state, then the
    // shadow and the buttons.
    void updateLayout();
    // Places the button groups (and widens the corner buttons when maximized).
    void updateButtons();
    // Active or inactive shadow, or none when maximized.
    void updateShadow();

    // The buttons left and right of the title, in the order the user set
    // (by default the app icon left; minimize, maximize, close right).
    KDecoration3::DecorationButtonGroup *m_leftButtons = nullptr;
    KDecoration3::DecorationButtonGroup *m_rightButtons = nullptr;
};
} // namespace WindowsModern
