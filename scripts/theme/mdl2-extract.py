#!/usr/bin/env python3
"""Every glyph of Segoe MDL2 Assets as an SVG, for mdl2-icons.py.

Reads the font file (SegMDL2.ttf, from a Windows copy: Microsoft's, never
shipped here) and writes one SVG per Private Use code point, named like
the exports mdl2-icons.py reads (uniE7E8_SegoeMDL2Assets.svg): the outline
in font units (2048 to the em), y pointing down, fill="currentColor".

Needs fontTools, e.g. in a throwaway virtual environment:
    python3 -m venv /tmp/ft && /tmp/ft/bin/pip install fonttools
    /tmp/ft/bin/python scripts/theme/mdl2-extract.py SegMDL2.ttf OUT_DIR
"""
import sys
from pathlib import Path

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont


def main(font_file: str, folder: str) -> None:
    font = TTFont(font_file)
    out = Path(folder).expanduser()
    out.mkdir(parents=True, exist_ok=True)
    em = font["head"].unitsPerEm
    glyphs = font.getGlyphSet()
    written = 0
    for code, name in sorted(font.getBestCmap().items()):
        if not 0xE000 <= code <= 0xF8FF:
            continue
        pen = SVGPathPen(glyphs)
        # Font outlines point y up from the baseline; SVG's y points down.
        glyphs[name].draw(TransformPen(pen, (1, 0, 0, -1, 0, em)))
        d = pen.getCommands()
        if not d:
            continue
        (out / f"uni{code:04X}_SegoeMDL2Assets.svg").write_text(
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {em} {em}">\n'
            f'   <path fill="currentColor" d="{d}" />\n</svg>\n')
        written += 1
    print(f"{written} glyphs written to {out}")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2])
