/*
 * SPDX-FileCopyrightText: 2026 Windows Modern contributors
 * SPDX-License-Identifier: GPL-2.0-or-later
 *
 * Windows 10's caption buttons: 46 px wide, lit all but their first column
 * when hovered or pressed, with 10 px glyphs on whole pixels. Buttons that
 * Windows 10 does not have keep the Aurorae theme's drawings (glyphs/).
 *
 * Glyphs are laid out in device pixels, so they stay sharp at fractional
 * scales (125%, 175%...): a 1 px line scaled by 1.75 would otherwise land
 * on one device pixel here and two there.
 */
#include "button.h"

#include "decoration.h"
#include "metrics.h"

#include <KDecoration3/DecoratedWindow>

#include <KColorUtils>

#include <QFile>
#include <QHash>
#include <QPainter>
#include <QPen>
#include <QSvgRenderer>
#include <QVariantAnimation>

namespace WindowsModern
{
using KDecoration3::DecorationButtonType;

namespace
{
// Windows 10's glyphs, measured at 100% on the 46 x 29 button canvas: a
// 10 x 10 box at 18, 9 drawn with a 1 px line. Maximize is the box's
// outline; minimize a line across it 1 px further right, on its row 5;
// restore two 8 px squares 2 px apart (front at the box's bottom-left, the
// back one's top and right showing); close the box's two diagonals.
constexpr int GlyphLeft = 18;
constexpr int GlyphTop = 9;
constexpr int GlyphSize = 10;
constexpr int MinimizeShift = 1;
constexpr int RestoreOffset = 2;

// A glyph's line: 1 px up to 150%, then 2 px (an assumption: only 100%
// was measured; Windows draws its glyphs from a font, scaled).
int glyphLine(qreal scale)
{
    return std::max(1, int(std::floor(scale + 0.25)));
}

// The button canvas in device pixels: whole device pixels from its top-left
// corner, mapped back to the logical px the painter takes.
struct DeviceCanvas {
    QTransform toLogical;
    QPoint origin;
    qreal scale;

    DeviceCanvas(const QPainter *painter, const QPointF &logicalOrigin)
    {
        const QTransform toDevice = painter->deviceTransform();
        toLogical = toDevice.inverted();
        origin = toDevice.map(logicalOrigin).toPoint();
        scale = toDevice.m11();
    }
    // A canvas length (logical px) in whole device px.
    int px(qreal logical) const
    {
        return qRound(logical * scale);
    }
    // Device px from the canvas's corner, as the painter's logical rect.
    QRectF rect(int x, int y, int w, int h) const
    {
        return toLogical.mapRect(QRectF(origin.x() + x, origin.y() + y, w, h));
    }
    QPointF point(qreal x, qreal y) const
    {
        return toLogical.map(QPointF(origin.x() + x, origin.y() + y));
    }
};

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
// Sizes are snapped to the device's pixels (fractional scaling).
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
    auto d = deco();
    const qreal height = maximized ? Metrics::MaxButtonLit : Metrics::ButtonHeight;
    setGeometry(QRectF(0, 0, d ? d->snapped(width) : width, d ? d->snapped(height) : height));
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
        const DeviceCanvas canvas(painter, area.topLeft());
        const int size = canvas.px(Metrics::IconSize);
        // The image for its device size (28 px at 175%), on whole pixels.
        const QPixmap pixmap = d->window()->icon().pixmap(QSize(Metrics::IconSize, Metrics::IconSize), canvas.scale);
        painter->save();
        painter->setRenderHint(QPainter::SmoothPixmapTransform, true);
        painter->drawPixmap(canvas.rect(0, canvas.px(top), size, size), pixmap, QRectF(pixmap.rect()));
        painter->restore();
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
        const QRectF lit = area.adjusted(d->snapped(1), 0, 0, 0);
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
    // The glyph's box and line in device px, from the canvas's corner.
    const DeviceCanvas canvas(painter, origin);
    const int line = glyphLine(canvas.scale);
    const int left = canvas.px(GlyphLeft);
    const int top = canvas.px(GlyphTop);
    const int size = canvas.px(GlyphSize);
    // Filled rects on whole device pixels: sharp, each drawn once.
    auto fill = [&](int x, int y, int w, int h) {
        if (w > 0 && h > 0) {
            painter->fillRect(canvas.rect(x, y, w, h), colour);
        }
    };
    auto outline = [&](int x, int y, int s) {
        fill(x, y, s, line);
        fill(x, y + s - line, s, line);
        fill(x, y + line, line, s - 2 * line);
        fill(x + s - line, y + line, line, s - 2 * line);
    };

    switch (type()) {
    case DecorationButtonType::Minimize:
        // On the box's middle row (row 5 of 10 at 100%).
        fill(left + canvas.px(MinimizeShift), top + (size - line + 1) / 2, size, line);
        return;
    case DecorationButtonType::Maximize:
        if (!isChecked()) {
            outline(left, top, size);
            return;
        }
        {
            // Restore: the front square, then what shows of the back one.
            const int offset = canvas.px(RestoreOffset);
            const int square = size - offset;
            outline(left, top + offset, square);
            const int backLeft = left + offset;
            fill(backLeft, top, square, line); // its top
            fill(left + size - line, top + line, line, square - line); // its right side
            fill(backLeft, top + line, line, offset - line); // its left side above the front
            fill(left + square, top + square - line, offset - line, line); // its bottom right of the front
        }
        return;
    case DecorationButtonType::Close:
        if (qFuzzyCompare(canvas.scale, 1.0)) {
            paintCross(painter, canvas.point(left, top), colour, background);
        } else {
            // Scaled, the measured pixels would turn into blocks: the
            // diagonals as antialiased lines across the box instead.
            painter->save();
            painter->setRenderHint(QPainter::Antialiasing, true);
            QPen pen(colour, line / canvas.scale, Qt::SolidLine, Qt::FlatCap);
            painter->setPen(pen);
            const qreal inset = 0.5;
            painter->drawLine(canvas.point(left + inset, top + inset), canvas.point(left + size - inset, top + size - inset));
            painter->drawLine(canvas.point(left + size - inset, top + inset), canvas.point(left + inset, top + size - inset));
            painter->restore();
        }
        return;
    default:
        break;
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
    constexpr int CrossSize = GlyphSize;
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
            painter->fillRect(QRectF(origin + QPointF(i, j), QSizeF(1, 1)), c);
        }
    }
}
} // namespace WindowsModern
