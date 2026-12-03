"""Derives the gap-filling sprites from the CUT sheet art only (recolours and compositions of existing sprites; nothing is drawn):
 - mountains composed from the sheet's boulders, with snow-capped variants
 - night-glow variants of trees (palette swap of the tree sprites)
python tools/derive_assets.py   (then it repacks the atlas)"""
import os, glob
import numpy as np
from PIL import Image
import cut_sheets as C
D = C.R + '/assets/sprites/'
def ld(n): return np.asarray(Image.open(D + n + '.png').convert('RGBA')).copy()
def idx(a): return C.snap(a[..., :3].astype(float))
def sv(a, n): Image.fromarray(a, 'RGBA').save(D + n + '.png')
def paint(a, mp, rows=None):
    ix = idx(a); m = a[..., 3] > 0
    for s, d in mp.items():
        sel = m & (ix == s)
        if rows is not None: sel &= rows
        a[sel] = list(C.PAL[d]) + [255]
    return a
# 2. mountains: boulder piles, rock sprites only
rl, rm, rs = (Image.open(D + f'pr_rock_{k}.png').convert('RGBA') for k in 'lms')
def mound(seed):
    cv = Image.new('RGBA', (40, 34), (0, 0, 0, 0)); fl = lambda im: im.transpose(Image.FLIP_LEFT_RIGHT)
    cv.alpha_composite(rl if seed % 2 else fl(rl), (0, 17)); cv.alpha_composite(fl(rl) if seed % 2 else rl, (15, 17))
    cv.alpha_composite(rm if seed < 2 else fl(rm), (11, 7)); cv.alpha_composite(rs if seed % 2 else fl(rs), (13 + seed, 0))
    return np.asarray(cv).copy()
for k in range(4):
    a = mound(k); sv(a, f'pr_mount_{k}')
    b = a.copy(); rows = np.zeros(a.shape[:2], bool); rows[:15] = True; b = paint(b, {4: 5, 3: 4, 2: 3}, rows); sv(b, f'pr_mountsnow_{k}')
# 3. night-glow trees (swap greens to teal/lime for an additive pass)
for n in ('pr_pine', 'pr_oak'):
    a = ld(n); sv(paint(a, {10: 7, 11: 8, 12: 8, 13: 9, 14: 9, 15: 16, 16: 16}), n + '_glow')
os.system(f'python {C.R}/tools/pack_atlas.py')
