#!/usr/bin/env python3
"""Build 111: Share Tech (Carrois, SIL OFL 1.1) cut a sixth larger for its size, for a phone. The licence keeps the name "Share"
for the original, so this one is "Ashfall Tech"; it stays under the OFL.   uifont.py share-tech.woff2 fonts/ashfall-tech.woff2"""
import sys
from fontTools.ttLib import TTFont
f = TTFont(sys.argv[1]); K = 1.17; u = f['head'].unitsPerEm; f['head'].unitsPerEm = round(u / K); n = f['head'].unitsPerEm
print('was', u, f['hhea'].ascent, f['hhea'].descent, 'now', n)
f['hhea'].ascent = f['OS/2'].usWinAscent = f['OS/2'].sTypoAscender = round(n * .97); f['hhea'].descent = f['OS/2'].sTypoDescender = -round(n * .27); f['OS/2'].usWinDescent = round(n * .27); f['hhea'].lineGap = f['OS/2'].sTypoLineGap = 0
for r in f['name'].names:
	if r.nameID in (1, 3, 4, 6, 16): r.string = 'AshfallTech' if r.nameID == 6 else 'Ashfall Tech'
f.flavor = 'woff2'; f.save(sys.argv[2])
