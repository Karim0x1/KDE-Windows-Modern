/*
 * SPDX-FileCopyrightText: 2026 Windows Modern contributors
 * SPDX-License-Identifier: GPL-2.0-or-later
 *
 * Windows 10's caption buttons: 46 px wide, lit all but their first column
 * when hovered or pressed, with 10 px glyphs on whole pixels. Buttons that
 * Windows 10 does not have keep the Aurorae theme's drawings (glyphs/).
 */
#include "button.h"

#include "decoration.h"
#include "metrics.h"

#include <KDecoration3/DecoratedWindow>

#include <KColorUtils>

#include <QFile>
#include <QHash>
#include <QPainter>
#include <QSvgRenderer>
#include <QVariantAnimation>

namespace WindowsModern
{
using KDecoration3::DecorationButtonType;

namespace
{
// Windows 10's glyphs, measured: 10 px drawn with a 1 px line, as filled
// rects on the 46 x 29 button canvas (x, y, width, height). Filled rects on
// whole pixels stay sharp; stroked lines would be smeared by antialiasing.
const QList<QRect> MinimizeGlyph{{19, 14, 10, 1}};
const QList<QRect> MaximizeGlyph{{18, 9, 10, 1}, {18, 18, 10, 1}, {18, 10, 1, 8}, {27, 10, 1, 8}};
const QList<QRect> RestoreGlyph{
    {18, 11, 8, 1}, {18, 18, 8, 1}, {18, 12, 1, 6}, {25, 12, 1, 6}, // front
    {20, 9, 8, 1}, {20, 10, 1, 1}, {27, 10, 1, 7}, {26, 16, 1, 1}, // back
};
// The close cross covers the maximize square's box: 10 x 10 px at 18, 9.
constexpr QPoint CrossOrigin{18, 9};
constexpr int CrossSize = 10;

// Buttons Windows 10 does not have keep the Aurorae theme's drawings
// (kdecoration/glyphs/<name>.svg, built into the plugin).

QString svgGlyph(DecorationButtonType type)
{
    switch (type) {
    case DecorationButtonType::OnAllDesktops:
        return QStringLiteral("alldesktops");
    case DecorationButtonType::KeepAbove:
        return QStringLiteral("keepabove");
    case DecorationButtonType::KeepBelow:
        return QStringLiteral("keepbelow");
    case DecorationButtonType::Shade:
        return QStringLiteral("shade");
    case DecorationButtonType::ContextHelp:
        return QStringLiteral("help");
    case DecorationButtonType::ExcludeFromCapture:
        return QStringLiteral("excludefromcapture");
    default:
        return {};
    }
}

// The drawing's SVG source, drawn in white (#ffffff) so paintGlyph() can
// recolour it by text replacement. Read once per name.
QByteArray svgSource(const QString &name)
{
    static QHash<QString, QByteArray> cache;
    auto it = cache.find(name);
    if (it == cache.end()) {
        QFile file(QStringLiteral(":/windowsmodern/glyphs/%1.svg").arg(name));
        it = cache.insert(name, file.open(QIODevice::ReadOnly) ? file.readAll() : QByteArray());
    }
    return *it;
}
} // namespace

Button::Button(DecorationButtonType type, Decoration *decoration, QObject *parent)
    : KDecoration3::DecorationButton(type, decoration, parent)
    , m_fade(new QVariantAnimation(this))
{
    m_fade->setEasingCurve(QEasingCurve::Linear);
    connect(m_fade, &QVariantAnimation::valueChanged, this, [this](const QVariant &value) {
        m_hover = value.toReal();
        update();
    });
    connect(this, &KDecoration3::DecorationButton::hoveredChanged, this, [this](bool hovered) {
        startFade(hovered);
    });
    connect(decoration->window(), &KDecoration3::DecoratedWindow::iconChanged, this, [this]() {
        update();
    });
    resetGeometry(decoration->window()->isMaximized());
}

// KDecoration's previews create buttons through the plugin factory, with
// the type and the decoration as arguments.
Button::Button(QObject *parent, const QVariantList &args)
    : Button(args.at(0).value<DecorationButtonType>(), args.at(1).value<Decoration *>(), parent)
{
}

KDecoration3::DecorationButton *Button::create(DecorationButtonType type, KDecoration3::Decoration *decoration, QObject *parent)
{
    auto d = qobject_cast<Decoration *>(decoration);
    if (!d) {
        return nullptr;
    }
    auto b = new Button(type, d, parent);
    const auto w = d->window();
    switch (type) {
    case DecorationButtonType::Close:
        b->setVisible(w->isCloseable());
        connect(w, &KDecoration3::DecoratedWindow::closeableChanged, b, &Button::setVisible);
        break;
    case DecorationButtonType::Minimize:
    case DecorationButtonType::Maximize: {
        // As on Windows: a window that can only minimize or only maximize
        // shows both buttons, the other one disabled; neither hides both.
        const bool minimize = type == DecorationButtonType::Minimize;
        auto sync = [b, w, minimize]() {
            b->setVisible(w->isMinimizeable() || w->isMaximizeable());
            b->setEnabled(minimize ? w->isMinimizeable() : w->isMaximizeable());
        };
        sync();
        connect(w, &KDecoration3::DecoratedWindow::minimizeableChanged, b, sync);
        connect(w, &KDecoration3::DecoratedWindow::maximizeableChanged, b, sync);
        break;
    }
    case DecorationButtonType::ContextHelp:
        b->setVisible(w->providesContextHelp());
        connect(w, &KDecoration3::DecoratedWindow::providesContextHelpChanged, b, &Button::setVisible);
        break;
    case DecorationButtonType::Shade:
        b->setVisible(w->isShadeable());
        connect(w, &KDecoration3::DecoratedWindow::shadeableChanged, b, &Button::setVisible);
        break;
    default:
        break;
    }
    return b;
}

Decoration *Button::deco() const
{
    return static_cast<Decoration *>(decoration());
}

// Caption buttons are 46 x 29 (21 rows maximized, the rows Windows 10
// lights); the app icon's button is the icon's width, a spacer 10 px.
void Button::resetGeometry(bool maximized)
{
    m_maximized = maximized;
    m_extension = QMarginsF();
    qreal width = Metrics::ButtonWidth;
    if (type() == DecorationButtonType::Menu || type() == DecorationButtonType::ApplicationMenu) {
        width = Metrics::IconSize;
    } else if (type() == DecorationButtonType::Spacer) {
        width = Metrics::SpacerWidth;
    }
    setGeometry(QRectF(0, 0, width, maximized ? Metrics::MaxButtonLit : Metrics::ButtonHeight));
}

// The geometry KDecoration hit-tests grows; m_extension remembers by how
// much, and paint() leaves that strip unpainted.
void Button::extend(Qt::Edge edge, qreal px)
{
    QRectF g = geometry();
    if (edge == Qt::LeftEdge) {
        g.adjust(-px, 0, 0, 0);
        m_extension.setLeft(m_extension.left() + px);
    } else if (edge == Qt::RightEdge) {
        g.adjust(0, 0, px, 0);
        m_extension.setRight(m_extension.right() + px);
    }
    setGeometry(g);
}

void Button::startFade(bool in)
{
    m_fade->stop();
    m_fade->setStartValue(m_hover);
    m_fade->setEndValue(in ? 1.0 : 0.0);
    // Linear, like Windows 10, over the part of a full fade still to go:
    // leaving a half-lit button takes half the fade-out time.
    const qreal left = in ? 1.0 - m_hover : m_hover;
    m_fade->setDuration(std::max(1, qRound(left * (in ? Metrics::FadeIn : Metrics::FadeOut))));
    m_fade->start();
}

void Button::paint(QPainter *painter, const QRectF &repaintArea)
{
    Q_UNUSED(repaintArea)
    auto d = deco();
    if (!d || !isVisible()) {
        return;
    }
    // The painted part (without the extension that only widens the target).
    const QRectF area = geometry().marginsRemoved(m_extension);

    // The app icon: 16 px on whole pixels (QIcon picks the 16 px image).
    if (type() == DecorationButtonType::Menu) {
        const int top = m_maximized ? Metrics::MaxIconTop : Metrics::IconTop - Metrics::Border;
        const QRect icon(qRound(area.x()), qRound(area.y()) + top, Metrics::IconSize, Metrics::IconSize);
        d->window()->icon().paint(painter, icon);
        return;
    }
    if (type() == DecorationButtonType::Spacer || type() == DecorationButtonType::ApplicationMenu) {
        return;
    }

    // Colours: the caption under the button, the glyph's, and what ends up
    // under the glyph (the caption, or the light laid over it).
    const bool close = type() == DecorationButtonType::Close;
    const QColor caption = d->captionColour();
    QColor glyph = d->glyphColour();
    QColor background = caption;

    painter->save();
    painter->setPen(Qt::NoPen);
    painter->setRenderHint(QPainter::Antialiasing, false);

    if (isEnabled()) {
        // Lit: all but the first column (Windows 10's only gap between
        // buttons), hovered (fading) or pressed (at once). A checked toggle
        // (keep above, on all desktops...) stays lit; maximize is "checked"
        // while maximized, which shows the restore glyph instead.
        const QRectF lit = area.adjusted(1, 0, 0, 0);
        const bool pressed = isPressed();
        const qreal amount = pressed ? 1.0 : (isChecked() && type() != DecorationButtonType::Maximize ? std::max<qreal>(m_hover, 1.0) : m_hover);
        if (amount > 0) {
            QColor fill;
            // Close turns red, its glyph white; the others take the
            // glyph colour at 10% (hover) or 20% (pressed). Mixed into the
            // caption here, so the fill is opaque and drawn once.
            if (close) {
                const QColor red = pressed ? Metrics::ClosePressed : Metrics::CloseHover;
                fill = KColorUtils::mix(caption, red, amount);
                glyph = KColorUtils::mix(glyph, Qt::white, amount);
            } else {
                const qreal alpha = (pressed ? Metrics::Pressed : Metrics::Hover) * amount;
                fill = KColorUtils::mix(caption, d->litColour(), alpha);
            }
            painter->fillRect(lit, fill);
            background = fill;
        }
    } else {
        // Disabled (e.g. maximize on a window that cannot): faint, unlit.
        glyph.setAlphaF(glyph.alphaF() * Metrics::Disabled);
    }

    // Glyphs sit on the 46 x 29 canvas; maximized, 4 px higher.
    const QPointF origin(area.x(), area.y() + (m_maximized ? Metrics::MaxGlyphShift : 0));
    paintGlyph(painter, origin, glyph, background);
    painter->restore();
}

void Button::paintGlyph(QPainter *painter, const QPointF &origin, const QColor &colour, const QColor &background) const
{
    const QList<QRect> *rects = nullptr;
    switch (type()) {
    case DecorationButtonType::Minimize:
        rects = &MinimizeGlyph;
        break;
    case DecorationButtonType::Maximize:
        rects = isChecked() ? &RestoreGlyph : &MaximizeGlyph;
        break;
    case DecorationButtonType::Close:
        paintCross(painter, origin, colour, background);
        return;
    default:
        break;
    }
    if (rects) {
        for (const QRect &r : *rects) {
            painter->fillRect(QRectF(r).translated(origin), colour);
        }
        return;
    }

    const QString name = svgGlyph(type());
    if (name.isEmpty()) {
        return;
    }
    // Recolour the white drawing, then let the glyph colour's alpha (a
    // disabled button's) through as the painter's opacity.
    QByteArray source = svgSource(name);
    const QByteArray hex = colour.name(QColor::HexRgb).toLatin1();
    source.replace("#ffffff", hex).replace("#FFFFFF", hex);
    QSvgRenderer renderer(source);
    painter->save();
    painter->setOpacity(painter->opacity() * colour.alphaF());
    painter->setRenderHint(QPainter::Antialiasing, true);
    renderer.render(painter, QRectF(origin, QSizeF(Metrics::ButtonWidth, Metrics::ButtonHeight)));
    painter->restore();
}

// Windows 10 antialiases its close cross in its own way, so it is drawn
// pixel by pixel: the two diagonals almost solid, the pixels beside them
// partly covered (more for a light cross on a dark or red background than
// for a dark one on white), the four ends at their own coverage. A plain
// antialiased 1 px line looks too thin beside it.
void Button::paintCross(QPainter *painter, const QPointF &origin, const QColor &colour, const QColor &background) const
{
    const auto coverage = KColorUtils::luma(colour) > KColorUtils::luma(background) ? Metrics::LightOnDark : Metrics::DarkOnLight;
    for (int j = 0; j < CrossSize; ++j) {
        for (int i = 0; i < CrossSize; ++i) {
            qreal a;
            if ((i == 0 || i == CrossSize - 1) && (j == 0 || j == CrossSize - 1)) {
                a = coverage.end;
            } else if (i == j || i + j == CrossSize - 1) {
                a = coverage.core;
            } else if (std::abs(i - j) == 1 || std::abs(i + j - (CrossSize - 1)) == 1) {
                a = coverage.side;
            } else {
                continue;
            }
            QColor c = colour;
            c.setAlphaF(colour.alphaF() * a);
            painter->fillRect(QRectF(origin + CrossOrigin + QPointF(i, j), QSizeF(1, 1)), c);
        }
    }
}
} // namespace WindowsModern
