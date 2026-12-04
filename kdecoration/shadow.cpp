/*
 * SPDX-FileCopyrightText: 2026 Windows Modern contributors
 * SPDX-License-Identifier: GPL-2.0-or-later
 *
 * Windows 10's shadow, pixel for pixel, from scripts/theme/win10-shadow.json
 * (the same data as the Aurorae theme's frame; see aurorae-frames.py):
 *
 *   corners  {tl, tr, bl, br}: 40 x 40 alpha values, Out px outside the
 *            window and Along px along its two sides (null on the window);
 *   profiles {left, right, top, bottom}: alpha 1..Out px from that side,
 *            away from the corners.
 *
 * KWin draws a decoration's shadow as nine pieces cut from one image around
 * innerShadowRect, the middle row and column stretched. The image here is
 * the window's corners with Out px of shadow round them and Along px of the
 * window on each side of a 1 px middle; the window's part is transparent.
 */
#include "shadow.h"

#include <QFile>
#include <QImage>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>

namespace WindowsModern
{
namespace
{
constexpr int Out = 24;
constexpr int Along = 16;

QJsonObject shadowData()
{
    QFile file(QStringLiteral(":/windowsmodern/win10-shadow.json"));
    if (!file.open(QIODevice::ReadOnly)) {
        return {};
    }
    return QJsonDocument::fromJson(file.readAll()).object();
}

// Alpha at a pixel outside the window, wx / wy px outward from the window's
// outermost column / row on the corner's sides (zero or less: along an edge).
qreal shadowAlpha(const QJsonObject &state, const QString &corner, int wx, int wy)
{
    const QString horiz = corner[1] == u'l' ? QStringLiteral("left") : QStringLiteral("right");
    const QString vert = corner[0] == u't' ? QStringLiteral("top") : QStringLiteral("bottom");
    const QJsonObject profiles = state[QStringLiteral("profiles")].toObject();
    if (wx <= 0 && wy <= 0) {
        return 0; // the window
    }
    if (wy <= -Along) {
        return profiles[horiz].toArray().at(wx - 1).toDouble();
    }
    if (wx <= -Along) {
        return profiles[vert].toArray().at(wy - 1).toDouble();
    }
    const int row = vert == QLatin1String("top") ? Out - wy : Along - 1 + wy;
    const int col = horiz == QLatin1String("left") ? Out - wx : Along - 1 + wx;
    return state[QStringLiteral("corners")].toObject()[corner].toArray().at(row).toArray().at(col).toDouble();
}

std::shared_ptr<KDecoration3::DecorationShadow> createShadow(const QJsonObject &state)
{
    const int side = 2 * (Out + Along) + 1;
    QImage image(side, side, QImage::Format_ARGB32_Premultiplied);
    image.fill(Qt::transparent);
    // The window's outermost columns and rows in the image.
    const int first = Out, last = side - 1 - Out;
    for (int y = 0; y < side; ++y) {
        for (int x = 0; x < side; ++x) {
            const bool left = x <= side / 2, top = y <= side / 2;
            const int wx = left ? first - x : x - last;
            const int wy = top ? first - y : y - last;
            const QString corner = QString(top ? u't' : u'b') + (left ? u'l' : u'r');
            const int a = qRound(shadowAlpha(state, corner, wx, wy) * 255);
            image.setPixel(x, y, qRgba(0, 0, 0, a)); // black: premultiplied as is
        }
    }
    auto shadow = std::make_shared<KDecoration3::DecorationShadow>();
    shadow->setPadding(QMarginsF(Out, Out, Out, Out));
    shadow->setInnerShadowRect(QRectF(Out + Along, Out + Along, 1, 1));
    shadow->setShadow(image);
    return shadow;
}
} // namespace

std::shared_ptr<KDecoration3::DecorationShadow> windowShadow(bool active)
{
    static const QJsonObject data = shadowData();
    static const auto activeShadow = createShadow(data[QStringLiteral("active")].toObject());
    static const auto inactiveShadow = createShadow(data[QStringLiteral("inactive")].toObject());
    return active ? activeShadow : inactiveShadow;
}
} // namespace WindowsModern
