/*
 * SPDX-FileCopyrightText: 2026 Windows Modern contributors
 * SPDX-License-Identifier: GPL-2.0-or-later
 *
 * Windows 10's title bar as a KDecoration3 plugin: the frame KWin draws
 * around every window (title bar, border, shadow). Sizes and fixed colours
 * are in metrics.h, the shadow in shadow.cpp, the caption buttons in
 * button.cpp; kdecoration/README.md explains how to build and try it.
 *
 * The frame of a restored window (logical px, 100% scale):
 *
 *     row 0        1 px border (translucent)
 *     rows 1-29    caption: [icon][5 px][title ...........][_][□][X]
 *     ...          the client (the app draws it)
 *     last row     1 px border
 *     + 1 px border on each side, the shadow outside (DecorationShadow)
 *
 * Maximized there is no border and no shadow, and only 22 caption rows:
 * Windows pushes a maximized window's frame past the screen's edges, and
 * this is what is left on screen (see metrics.h).
 *
 * Colours come from the window (DecoratedWindow::color), not from fixed
 * values: KWin hands each window the colours of its colour scheme (the
 * global one, the one an app chose for its window, or a window rule's), so
 * the title bar follows the app. Only the border and the close button's
 * red are fixed, as on Windows 10.
 */
#include "decoration.h"

#include "button.h"
#include "metrics.h"
#include "shadow.h"

#include <KDecoration3/DecoratedWindow>
#include <KDecoration3/DecorationButtonGroup>
#include <KDecoration3/DecorationSettings>
#include <KDecoration3/ScaleHelpers>

#include <KColorUtils>
#include <KPluginFactory>

#include <QPainter>
#include <QTimer>

// The plugin's entry point. KWin asks it for a Decoration per window; KCMs
// (the decoration picker's preview) also create Buttons through it.
K_PLUGIN_FACTORY_WITH_JSON(WindowsModernDecorationFactory,
                           "windowsmodern.json",
                           registerPlugin<WindowsModern::Decoration>();
                           registerPlugin<WindowsModern::Button>();)

namespace WindowsModern
{

Decoration::Decoration(QObject *parent, const QVariantList &args)
    : KDecoration3::Decoration(parent, args)
{
}

// Both directions: a window maximized only vertically or horizontally
// keeps its border and full caption, as on Windows 10.
bool Decoration::isMaximized() const
{
    return window()->isMaximized();
}

// A restored window always has side borders (at least a device pixel).
bool Decoration::showsMaximized() const
{
    return borderLeft() <= 0;
}

// The title bar takes the window's background (its palette's Window
// colour), so it runs on into the window: the global colour scheme's, the
// one an app chose for its window (KDE apps with a colour scheme menu), or
// one forced by a window rule. Not the scheme's [WM] title bar colours:
// those are one fixed colour for every window.
QColor Decoration::captionColour() const
{
    return window()->color(window()->isActive() ? QPalette::Active : QPalette::Inactive, QPalette::Window);
}

// What a hovered or pressed button mixes into the caption (10% / 20%), and
// the active title and glyphs: the window's text colour (white on a dark
// window, black on a light one, as on Windows 10).
QColor Decoration::litColour() const
{
    return window()->color(QPalette::Active, QPalette::WindowText);
}

// The title. Inactive, Windows 10 greys it part of the way to the caption:
// #999999 on white (40% of the way from the caption to black), #AAAAAA on
// #2B2B2B in dark mode (60% of the way to white).
QColor Decoration::textColour() const
{
    if (window()->isActive()) {
        return litColour();
    }
    return KColorUtils::mix(captionColour(), litColour(), isDark() ? Metrics::InactiveTitleDark : Metrics::InactiveTitleLight);
}

// The caption buttons' glyphs. Windows 10 greys them in an inactive window
// further than the title: #808080 on #2B2B2B (dark), #999999 on white
// (light). Both are 40% of the way from the inactive caption to the active
// glyph colour, which also gives a sensible grey for any other scheme.
QColor Decoration::glyphColour() const
{
    if (window()->isActive()) {
        return litColour();
    }
    return KColorUtils::mix(captionColour(), litColour(), Metrics::InactiveGlyph);
}

// Dark or light, from the window's own colours: decides which of Windows
// 10's two border colours to use (and so works for any colour scheme).
bool Decoration::isDark() const
{
    return KColorUtils::luma(litColour()) > KColorUtils::luma(window()->color(QPalette::Active, QPalette::Window));
}

// Fractional scaling: KWin draws the frame at the screen's scale, so a
// length that is whole in logical px can end mid-pixel (46 px at 175% is
// 80.5 device px). Sizes and positions are moved onto the device grid, as
// Breeze does; at 100% and 200% nothing changes.
qreal Decoration::snapped(qreal length) const
{
    return KDecoration3::snapToPixelGrid(length, window()->nextScale());
}

// Windows 10 keeps its window border one pixel thin at every scale.
qreal Decoration::borderWidth() const
{
    return KDecoration3::pixelSize(window()->nextScale()) * Metrics::Border;
}

bool Decoration::init()
{
    auto w = window();
    auto s = settings();

    m_leftButtons = new KDecoration3::DecorationButtonGroup(KDecoration3::DecorationButtonGroup::Position::Left, this, &Button::create);
    m_rightButtons = new KDecoration3::DecorationButtonGroup(KDecoration3::DecorationButtonGroup::Position::Right, this, &Button::create);

    // Borders, title bar and buttons move when the window is maximized,
    // shaded or resized.
    connect(w, &KDecoration3::DecoratedWindow::maximizedChanged, this, &Decoration::updateLayout);
    connect(w, &KDecoration3::DecoratedWindow::shadedChanged, this, &Decoration::updateLayout);
    connect(w, &KDecoration3::DecoratedWindow::widthChanged, this, &Decoration::updateLayout);
    // The window moved to a screen of another scale: snap again.
    connect(w, &KDecoration3::DecoratedWindow::nextScaleChanged, this, &Decoration::updateLayout);
    connect(w, &KDecoration3::DecoratedWindow::scaleChanged, this, [this]() {
        update();
    });
    // Activation changes every colour and the shadow (Windows 10's inactive
    // shadow is smaller and lighter).
    connect(w, &KDecoration3::DecoratedWindow::activeChanged, this, [this]() {
        updateShadow();
        update();
    });
    // The window was given another colour scheme (by the app or a rule).
    connect(w, &KDecoration3::DecoratedWindow::paletteChanged, this, [this]() {
        update();
    });
    connect(w, &KDecoration3::DecoratedWindow::captionChanged, this, [this]() {
        update(titleBar());
    });

    // The user changed the button layout (System Settings → Window
    // Decorations → Titlebar Buttons): the groups create and drop buttons
    // on these signals too, so place them once that is done.
    auto relayout = [this]() {
        QTimer::singleShot(0, this, &Decoration::updateLayout);
    };
    connect(s.get(), &KDecoration3::DecorationSettings::decorationButtonsLeftChanged, this, relayout);
    connect(s.get(), &KDecoration3::DecorationSettings::decorationButtonsRightChanged, this, relayout);
    connect(s.get(), &KDecoration3::DecorationSettings::reconfigured, this, relayout);
    // The title font ([WM] activeFont, Segoe UI 9 pt from install-fonts.sh).
    connect(s.get(), &KDecoration3::DecorationSettings::fontChanged, this, [this]() {
        update();
    });

    // KWin applies new borders in its own time (once the app has drawn
    // itself at its new size): change the shadow, lay the buttons out and
    // paint again then. A shadow dropped or added before (when the state
    // changes) changes the area KWin draws while the window keeps its old
    // size, and the Maximize animation draws the window off by the
    // shadow's size for a frame.
    connect(this, &KDecoration3::Decoration::bordersChanged, this, [this]() {
        setOpaque(showsMaximized());
        updateShadow();
        updateButtons();
    });

    updateLayout();
    updateShadow();
    return true;
}

// The frame's geometry: borders (what KWin adds around the client),
// resize-only borders (invisible, outside the frame), the title bar (where
// a drag moves the window) and the buttons.
//
// The Window border size setting (Tiny, Normal, ...) is not used: Windows 10
// has a 1 px border, and its resize area is the invisible one around it.
void Decoration::updateLayout()
{
    const bool maximized = isMaximized();
    const qreal width = window()->width();
    if (maximized) {
        const qreal caption = snapped(Metrics::MaxCaption);
        setBorders(QMarginsF(0, caption, 0, 0));
        setResizeOnlyBorders(QMarginsF());
        setTitleBar(QRectF(0, 0, width, caption));
    } else {
        const qreal b = borderWidth();
        const qreal caption = snapped(Metrics::Caption);
        setBorders(QMarginsF(b, b + caption, b, b));
        setResizeOnlyBorders(QMarginsF(Metrics::ResizeSides, Metrics::ResizeTop, Metrics::ResizeSides, Metrics::ResizeSides));
        // The top border resizes; the caption below it moves the window.
        setTitleBar(QRectF(b, b, width, caption)); // width: the client's, between the side borders
    }
    updateButtons();
}

// Places the caption buttons. KDecoration3's button groups lay their
// buttons side by side from the group's position; each Button sizes itself
// (Button::resetGeometry) and can reach past its painted area
// (Button::extend) so that a maximized window's corner buttons take the
// screen's edge pixels, as Fitts' law wants and Windows does.
void Decoration::updateButtons()
{
    const bool maximized = showsMaximized();
    // The frame's width from the client's: borders set a moment ago may not
    // be applied yet.
    const qreal border = maximized ? 0 : borderWidth();
    const qreal width = window()->width() + 2 * border;

    const auto all = m_leftButtons->buttons() + m_rightButtons->buttons();
    for (KDecoration3::DecorationButton *b : all) {
        static_cast<Button *>(b)->resetGeometry(maximized);
    }

    // Left: the app icon 8 px inside the border; maximized, the first button
    // reaches the screen's left edge so the corner pixel opens the menu.
    const auto left = m_leftButtons->buttons();
    if (!left.isEmpty()) {
        if (maximized) {
            static_cast<Button *>(left.front())->extend(Qt::LeftEdge, snapped(Metrics::MaxIconLeft));
            m_leftButtons->setPos(QPointF(0, 0));
        } else {
            m_leftButtons->setPos(QPointF(border + snapped(Metrics::IconLeft - Metrics::Border), border));
        }
    }

    // Right: against the right border; maximized, Windows 10 stops 2 px
    // short of the screen's edge, and the last button reaches it anyway.
    const auto right = m_rightButtons->buttons();
    if (!right.isEmpty()) {
        if (maximized) {
            static_cast<Button *>(right.back())->extend(Qt::RightEdge, snapped(Metrics::MaxRightInset));
            m_rightButtons->setPos(QPointF(snapped(width - m_rightButtons->geometry().width()), 0));
        } else {
            m_rightButtons->setPos(QPointF(snapped(width - border - m_rightButtons->geometry().width()), border));
        }
    }
    update();
}

// Windows 10's shadow, measured pixel by pixel (shadow.cpp). None when
// maximized, as on Windows 10: it would fall on the taskbar.
void Decoration::updateShadow()
{
    setShadow(showsMaximized() ? nullptr : windowShadow(window()->isActive()));
}

// Paints the frame in the decoration's coordinates (0, 0 is the frame's
// top-left, the border's first pixel; KWin scales the painter for
// fractional scaling). The client is drawn by the app over the inside.
// Drawn for the borders KWin shows (showsMaximized()), not the window's
// state, which runs ahead of them while the app redraws.
void Decoration::paint(QPainter *painter, const QRectF &repaintArea)
{
    const bool maximized = showsMaximized();
    const QRectF frame = rect();

    painter->save();
    painter->setPen(Qt::NoPen);
    painter->setRenderHint(QPainter::Antialiasing, false);
    const qreal b = maximized ? 0 : borderWidth();

    // The border (none when maximized): four strips, so its translucent
    // colour is laid once on every pixel.
    if (!maximized) {
        const auto &colours = isDark() ? Metrics::DarkBorder : Metrics::LightBorder;
        const QColor border = window()->isActive() ? colours.active : colours.inactive;
        painter->fillRect(QRectF(frame.left(), frame.top(), frame.width(), b), border);
        painter->fillRect(QRectF(frame.left(), frame.bottom() - b, frame.width(), b), border);
        painter->fillRect(QRectF(frame.left(), frame.top() + b, b, frame.height() - 2 * b), border);
        painter->fillRect(QRectF(frame.right() - b, frame.top() + b, b, frame.height() - 2 * b), border);
    }

    // The caption, under the top border (restored) or from the screen's
    // top edge (maximized): all of the top border KWin shows, so no row of
    // it is left see-through.
    const QRectF caption(b, b, frame.width() - 2 * b, borderTop() - b);
    painter->fillRect(caption, captionColour());
    painter->restore();

    // The title: Segoe UI 9 pt (the font KWin gives decorations), left
    // aligned 5 px after the icon, centred in the caption's 29 rows (3 of
    // them above the screen when maximized, which puts it where Windows 10
    // does), cut short with an ellipsis before the buttons.
    const QRectF leftGroup = m_leftButtons->geometry();
    const QRectF rightGroup = m_rightButtons->geometry();
    const qreal textLeft = m_leftButtons->buttons().isEmpty() ? snapped(maximized ? Metrics::MaxIconLeft : Metrics::IconLeft)
                                                              : leftGroup.right() + snapped(Metrics::TitleGap);
    const qreal textRight = m_rightButtons->buttons().isEmpty() ? caption.right() : rightGroup.left();
    const QRectF textRect(textLeft, maximized ? snapped(Metrics::MaxTitleTop) : b, std::max<qreal>(0, textRight - textLeft), snapped(Metrics::Caption));
    if (textRect.width() > 0 && textRect.intersects(repaintArea)) {
        painter->save();
        painter->setFont(settings()->font());
        painter->setPen(textColour());
        const QString text = painter->fontMetrics().elidedText(window()->caption(), Qt::ElideRight, textRect.width());
        painter->drawText(textRect, Qt::AlignLeft | Qt::AlignVCenter | Qt::TextSingleLine, text);
        painter->restore();
    }

    // The buttons last, over the caption (button.cpp).
    m_leftButtons->paint(painter, repaintArea);
    m_rightButtons->paint(painter, repaintArea);
}
} // namespace WindowsModern

#include "decoration.moc"
