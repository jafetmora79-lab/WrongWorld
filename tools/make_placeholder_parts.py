"""PLACEHOLDER part sprites (assets/sprites/p_*.png) so the composer can be built and tested before the real part art exists.
Drop real PNGs with the same file names into assets/sprites/ and re-run pack_atlas.py to replace them. Palette: docs/PALETTE.md (locked)."""
import os
from PIL import Image
P = {'o': '#151728', 'e': '#8f5a3c', 'E': '#b8763f', 'r': '#a5435b', 'R': '#e8949a', 'g': '#6fd0c0', 'G': '#d5f966', 'k': '#483f61', 'K': '#6e6485', 's': '#f1efe0'}
PARTS = {
    'p_crest': ["..o.o.", ".oEoEo", ".oEEEo", "oEeEer", ".orrro"],
    'p_stripe': ["..oo..oo", ".okk.okk", "okko.kko", "oo..oo.."],
    'p_spot': [".og..og.", "ogGo.ogG", ".oo...oo"],
}
out = os.path.join(os.path.dirname(__file__), '..', 'assets', 'sprites')
for n, rows in PARTS.items():
    w = max(map(len, rows)); im = Image.new('RGBA', (w, len(rows)), (0, 0, 0, 0)); px = im.load()
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c != '.': px[x, y] = tuple(int(P[c][i:i + 2], 16) for i in (1, 3, 5)) + (255,)
    im.save(os.path.join(out, n + '.png'))
print(list(PARTS))
