/*
 * SPDX-FileCopyrightText: 2026 Windows Modern contributors
 * SPDX-License-Identifier: GPL-2.0-or-later
 *
 * Windows 10's title bar, measured in a Windows 10 22H2 VM at 100% (dark:
 * File Explorer in dark app mode; light: Notepad, Settings). Sizes are in
 * logical pixels; docs/STYLE.md has the measurements.
 */
#pragma once

#include <QColor>

namespace WindowsModern
{
namespace Metrics
{
// A restored window: a 1 px border all round, a 29 px caption under the top one.
constexpr int Border = 1;
constexpr int Caption = 29;

// Caption buttons: 46 px wide; hovered or pressed, all but their first
// column is lit. Glyphs are placed on this 46 x 29 canvas.
constexpr int ButtonWidth = 46;
constexpr int ButtonHeight = 29;

// The app icon (the window menu): 16 px, 9 px from the window's left edge
// (8 px inside the border), its rows 7-22; the title starts 5 px after it.
constexpr int IconSize = 16;
constexpr int IconLeft = 9;
constexpr int IconTop = 7;
constexpr int TitleGap = 5;
constexpr int SpacerWidth = 10;

// Maximized, Windows pushes the window's frame past the screen's edges:
// 22 caption rows are left on screen, the buttons lit on the top 21, their
// glyphs 4 px higher than restored, the icon at x 2, rows 3-18, and the
// buttons end 2 px before the screen's right edge. Here the last button
// still reaches the edge (and the icon the top-left corner), so the pointer
// pushed into a corner hits them; only their painting stops where Windows'.
constexpr int MaxCaption = 22;
constexpr int MaxButtonLit = 21;
constexpr int MaxGlyphShift = -4;
constexpr int MaxIconLeft = 2;
constexpr int MaxIconTop = 3;
constexpr int MaxRightInset = 2;
// The title's text box: the caption's 29 rows, 3 of them above the screen
// when maximized (the text is centred in it, as on Windows 10).
constexpr int MaxTitleTop = -3;

// Windows 10 resizes from 7 invisible px beside and below a window, and
// from the top border; KWin gets 3 more px above it.
constexpr int ResizeSides = 7;
constexpr int ResizeTop = 3;

// Hover fades in over 150 ms and out over 200 ms.
constexpr int FadeIn = 150;
constexpr int FadeOut = 200;

// Lit buttons: the glyph colour at 10% (hover) / 20% (pressed) over the
// caption; close red with a white glyph.
constexpr qreal Hover = 0.10;
constexpr qreal Pressed = 0.20;
inline const QColor CloseHover{0xE8, 0x11, 0x23};
inline const QColor ClosePressed{0xF1, 0x70, 0x7A};
// A disabled button's glyph, of the normal glyph's opacity.
constexpr qreal Disabled = 0.30;
// An inactive window's glyphs: 40% of the way from the inactive caption to
// the active glyph colour (dark #808080 on #2B2B2B, light #999999 on white).
constexpr qreal InactiveGlyph = 0.40;
// An inactive window's title, as a mix from the caption to the text colour
// (Windows 10: #999999 on white, #AAAAAA on #2B2B2B).
constexpr qreal InactiveTitleLight = 0.40;
constexpr qreal InactiveTitleDark = 0.60;

// The border, translucent so it tints what lies behind it. Windows draws it
// over the window's shadow; KWin draws no shadow under a window, so these
// have the shadow folded in (measured against the same screen without it).
struct BorderColours {
    QColor active, inactive;
};
inline const BorderColours DarkBorder{QColor(58, 58, 58, qRound(0.67 * 255)), QColor(80, 80, 80, qRound(0.49 * 255))};
inline const BorderColours LightBorder{QColor(38, 38, 38, qRound(0.66 * 255)), QColor(86, 86, 86, qRound(0.50 * 255))};

// The close cross, 10 x 10 px, antialiased as Windows 10 draws it: coverage
// of the diagonals' pixels, of the pixels beside them, and of the four ends.
// A glyph lighter than its background is drawn bolder than a dark one.
struct CrossCoverage {
    qreal core, side, end;
};
constexpr CrossCoverage LightOnDark{0.973, 0.37, 0.79};
constexpr CrossCoverage DarkOnLight{0.973, 0.20, 1.0};
} // namespace Metrics
} // namespace WindowsModern
