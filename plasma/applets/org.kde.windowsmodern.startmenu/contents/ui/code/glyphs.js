/*
    SPDX-FileCopyrightText: 2026 Windows Modern contributors

    SPDX-License-Identifier: GPL-3.0-or-later
*/

.pragma library

// Start's 16 px line glyphs, in Windows 10's 1 px style (Windows draws
// them from Segoe MDL2 Assets, which Linux lacks). COLOR is replaced by
// the glyph's colour (Kirigami.Icon recolours theme icons only).
var shapes = {
    "restart": "<path fill=\"none\" stroke=\"COLOR\" stroke-width=\"1\" d=\"M9.13 1.60A6.5 6.5 0 1 1 2.37 4.75 M2.6 1.5v4h4\"/>",
    "sleep": "<path fill=\"none\" stroke=\"COLOR\" stroke-width=\"1\" d=\"M10.5 1.5a6.5 6.5 0 1 0 4 10.2a5.6 5.6 0 0 1 -4 -10.2z\"/>",
    "document": "<path fill=\"none\" stroke=\"COLOR\" stroke-width=\"1\" d=\"M2.5 0.5h7l4 4v11h-11z M9.5 0.5v4h4\"/>",
    "download": "<path fill=\"none\" stroke=\"COLOR\" stroke-width=\"1\" d=\"M8 0.5v10 M3.5 6l4.5 4.5 4.5-4.5 M0.5 14.5h15\"/>",
    "folder": "<path fill=\"none\" stroke=\"COLOR\" stroke-width=\"1\" d=\"M0.5 2.5h5l1.5 1.5h8.5v9.5h-15z M0.5 5.5h15\"/>",
    "menu": "<path fill=\"none\" stroke=\"COLOR\" stroke-width=\"1\" d=\"M0 3.5H16M0 7.5H16M0 11.5H16\"/>",
    "power": "<path fill=\"none\" stroke=\"COLOR\" stroke-width=\"1\" d=\"M8 0.5V7.5 M12.18 3.52A6.5 6.5 0 1 1 3.82 3.52\"/>",
    "settings": "<path fill=\"none\" stroke=\"COLOR\" stroke-width=\"1\" stroke-linejoin=\"round\" d=\"M8.55 2.43L10.18 0.82L11.54 1.39L11.55 3.67L12.33 4.45L14.61 4.46L15.18 5.82L13.57 7.45L13.57 8.55L15.18 10.18L14.61 11.54L12.33 11.55L11.55 12.33L11.54 14.61L10.18 15.18L8.55 13.57L7.45 13.57L5.82 15.18L4.46 14.61L4.45 12.33L3.67 11.55L1.39 11.54L0.82 10.18L2.43 8.55L2.43 7.45L0.82 5.82L1.39 4.46L3.67 4.45L4.45 3.67L4.46 1.39L5.82 0.82L7.45 2.43z\"/><circle fill=\"none\" stroke=\"COLOR\" stroke-width=\"1\" cx=\"8\" cy=\"8\" r=\"2.5\"/>",
    "user": "<circle fill=\"none\" stroke=\"COLOR\" stroke-width=\"1\" cx=\"8\" cy=\"5\" r=\"3.5\"/><path fill=\"none\" stroke=\"COLOR\" stroke-width=\"1\" d=\"M1.5 15.5a6.5 6.5 0 0 1 13 0\"/>"
};

// The glyph in colour (r, g, b, a from 0 to 1).
function svg(name, r, g, b, a) {
    const shape = shapes[name];
    if (!shape) {
        return "";
    }
    const rgb = "rgb(" + [r, g, b].map(v => Math.round(v * 255)).join(",") + ")";
    return '<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16">'
        + '<g opacity="' + a + '">' + shape.split('"COLOR"').join('"' + rgb + '"') + '</g></svg>';
}
