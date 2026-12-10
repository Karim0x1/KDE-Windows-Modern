/*
 * SPDX-FileCopyrightText: 2026 Windows Modern contributors
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
#pragma once

#include <KDecoration3/DecorationButton>

#include <QMarginsF>
#include <QVariant>

class QVariantAnimation;

namespace WindowsModern
{
class Decoration;

/*
 * A caption button (minimize, maximize, close, the app icon, ...).
 * KDecoration3 handles its input: hover, press and click, and the action a
 * click runs (DecorationButtonType). This class sizes and paints it the
 * Windows 10 way (button.cpp).
 */
class Button : public KDecoration3::DecorationButton
{
    Q_OBJECT

public:
    Button(KDecoration3::DecorationButtonType type, Decoration *decoration, QObject *parent = nullptr);
    // For KDecoration's previews (the plugin factory).
    explicit Button(QObject *parent, const QVariantList &args);

    // Called by the button groups for each button in the user's layout.
    // Sets when the button shows (e.g. close only for closeable windows).
    static KDecoration3::DecorationButton *create(KDecoration3::DecorationButtonType type, KDecoration3::Decoration *decoration, QObject *parent);

    // The lit background (hover, pressed) and the glyph, or the app icon.
    void paint(QPainter *painter, const QRectF &repaintArea) override;

    // Back to the button's own size (restored or maximized), at 0, 0.
    void resetGeometry(bool maximized);
    // Grow the clickable area by px past one side, painting nothing there:
    // a maximized window's corner buttons reach the screen's edge.
    void extend(Qt::Edge edge, qreal px);

private:
    Decoration *deco() const;
    // Fades the hover light in (150 ms) or out (200 ms) from where it is.
    void startFade(bool in);
    // The glyph on the 46 x 29 button canvas whose top-left is origin.
    // background: the colour under it, which decides how the close cross
    // is antialiased.
    void paintGlyph(QPainter *painter, const QPointF &origin, const QColor &colour, const QColor &background) const;
    // Windows 10's close cross at 100%, pixel by pixel from the box's
    // top-left (see Metrics::CrossCoverage).
    void paintCross(QPainter *painter, const QPointF &origin, const QColor &colour, const QColor &background) const;

    // Laid out for a maximized window: shorter, glyphs 4 px higher.
    bool m_maximized = false;
    // How far the clickable area reaches past the painted one (extend()).
    QMarginsF m_extension;
    // The hover light, 0 (none) to 1 (full), animated by m_fade.
    qreal m_hover = 0;
    QVariantAnimation *m_fade;
};
} // namespace WindowsModern
