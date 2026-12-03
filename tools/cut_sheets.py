"""Cut the AI reference sheets (docs/ref/sheets) into native-grid sprites on the LOCKED palette.
Per sprite: find it as a connected blob, estimate its art-pixel size from the sheet, take the majority palette index per cell,
clean lone pixels, fill enclosed holes (eyes), add the 1px outline ring.  Output goes to assets/staging/<sheet>/ until approved.
usage: python tools/cut_sheets.py [sheet ...]"""
import os, sys, json
import numpy as np
from PIL import Image
from collections import Counter
from scipy import ndimage as ndi
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
PAL = np.array([[int(p['hex'][i:i + 2], 16) for i in (1, 3, 5)] for p in json.load(open(R + '/assets/palette.json'))])
W = np.array([1.0, 1.25, 0.9])   # a little extra weight on green keeps leaf/olive/teal apart
NAMES = {
 'props': 'pine pine_snow tree_burnt oak bush_berry  rock_s rock_m rock_l crystal_s crystal_m crystal_l  fire_0 fire_1 fire_2 fire_3 embers mushroom cactus lily  egg nest bones carcass spore'.split(),
 'terrain_tiles': 'grass_0 grass_1 dgrass_0 dgrass_1 sand_0 sand_1 rock_0 rock_1  crystal_0 crystal_1 scorch_0 scorch_1 snow_0 snow_1 ash_0 ash_1  shallow_0 shallow_1 deep_0 deep_1 river_0 river_1 coast_0 coast_1  cliff_0 cliff_1 edge_sand_0 edge_sand_1 edge_snow_0 edge_snow_1'.split(),
 'ui_icons': 'law_night law_inverse law_birth law_fever law_spont law_crystal  law_stone law_hunger law_immortal law_evolve law_blood law_frozen  lock magnify bestiary tree star hourglass  emote_alert emote_love emote_sleep emote_ask w_rain w_snow w_blood w_fire'.split(),
 'creatures_adapt': 'g_sand g_moss g_red g_golem  g_flower g_bone g_crystal g_glow  s_snow s_night s_lava s_desert  s_thorn s_ribbed s_crystal s_blood'.split(),
 'terrain_base': ' '.join(f'{m}_{k}' for m in 'grass dgrass sand rock shallow deep snow scorch crystal ash river ice'.split() for k in range(4)).split(),
 'terrain_edges': ' '.join(f'{pr}_{pc}' for pr in 'grass_sand sand_shallow grass_shallow shallow_deep grass_snow rock_grass grass_cliff snow_ice'.split() for pc in 'edge outer inner'.split()).split(),
 'creatures_new': 'c_beetle c_glowbeetle c_snail j_jelly  f_bird f_phoenix w_plant gl_golem  sw_ice f_firebird sw_swamp t_turtle  gl_mammoth c_crab gh_ghoul b_blob'.split(),
}
PX = {'terrain_base': 0, 'terrain_edges': 0, 'props': 11.3, 'terrain_tiles': 0, 'ui_icons': 11.1, 'creatures_adapt': float(os.environ.get('PXA', 6.9)), 'creatures_new': float(os.environ.get('PXN', 8.2))}   # art-pixel size on the sheet; 0 = tiles forced to 16x16
TILE = {'terrain_tiles', 'terrain_base', 'terrain_edges'}
RING = {'props', 'creatures_adapt', 'creatures_new'}

def lab(rgb):
    c = np.asarray(rgb, float) / 255; c = np.where(c > 0.04045, ((c + 0.055) / 1.055) ** 2.4, c / 12.92)
    xyz = c @ np.array([[0.4124, 0.2126, 0.0193], [0.3576, 0.7152, 0.1192], [0.1805, 0.0722, 0.9505]]) / np.array([0.95047, 1.0, 1.08883])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116); return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)
PAL_LAB = lab(PAL)
WT = [np.array([0.7, 1.4, 1.4])]
def snap(rgb):
    L = lab(rgb); d = ((L[..., None, :] - PAL_LAB[None, None]) ** 2 * WT[0]).sum(-1); return d.argmin(-1)

def blobs(a, bg, expect):
    m = np.abs(a - bg).sum(2) > 60
    m = ndi.binary_opening(m, iterations=1)
    for it in (6, 9, 13, 18):                                   # grow until the blob count stops exceeding what we expect
        lab, n = ndi.label(ndi.binary_dilation(m, iterations=it))
        objs = [o for o in ndi.find_objects(lab) if (o[0].stop - o[0].start) * (o[1].stop - o[1].start) > 2500]
        if len(objs) <= expect: break
    return objs, m

def order(objs):
    cy = sorted(((o[0].start + o[0].stop) / 2, i) for i, o in enumerate(objs)); rows = []; 
    for y, i in cy:
        if rows and y - rows[-1][-1][0] < 90: rows[-1].append((y, i))
        else: rows.append([(y, i)])
    out = []
    for r in rows: out += sorted((i for _, i in r), key=lambda i: objs[i][1].start)
    return [objs[i] for i in out]

def cut(a, m, box, px, ring, tile):
    ys, xs = box; y0, y1, x0, x1 = ys.start, ys.stop, xs.start, xs.stop
    if tile: y0 += 7; y1 -= 7; x0 += 7; x1 -= 7        # skip the rounded, anti-aliased tile border
    w, h = x1 - x0, y1 - y0
    if tile: cw = ch = 16; px_w, px_h = w / 16, h / 16
    else: cw, ch = max(4, round(w / px)), max(4, round(h / px)); px_w, px_h = w / cw, h / ch
    idx = snap(a[y0:y1, x0:x1]); mk = m[y0:y1, x0:x1] if not tile else np.ones((h, w), bool)
    out = np.full((ch, cw), -1)
    for j in range(ch):
        for i in range(cw):
            ya, yb, xa, xb = int(j * px_h), int((j + 1) * px_h), int(i * px_w), int((i + 1) * px_w)
            mm = mk[ya:yb, xa:xb]
            if mm.size == 0 or mm.mean() < 0.4: continue
            cnt = Counter(idx[ya:yb, xa:xb][mm].tolist()); tot = sum(cnt.values()); c = cnt.most_common(1)[0][0]
            feat = [k for k, v in cnt.items() if v / tot >= 0.3 and k != c and (PAL[k].sum() < 150 or (PAL[k].max() > 215 and PAL[k].min() < 110))]
            if feat and not tile: c = max(feat, key=lambda k: cnt[k])
            out[j, i] = c
    if not tile:
        for _ in range(2):                                      # lone pixels
            nw = out.copy()
            for j in range(ch):
                for i in range(cw):
                    c = out[j, i]
                    if c < 0: continue
                    nb = [out[jj, ii] for jj, ii in ((j - 1, i), (j + 1, i), (j, i - 1), (j, i + 1)) if 0 <= jj < ch and 0 <= ii < cw]
                    if c not in nb and sum(v >= 0 for v in nb) <= 1: nw[j, i] = -1
            out = nw
        seen = np.zeros(out.shape, bool); st = [(j, i) for j in range(ch) for i in range(cw) if (j in (0, ch - 1) or i in (0, cw - 1)) and out[j, i] < 0]
        while st:
            j, i = st.pop()
            if seen[j, i] or out[j, i] >= 0: continue
            seen[j, i] = True
            for jj, ii in ((j - 1, i), (j + 1, i), (j, i - 1), (j, i + 1)):
                if 0 <= jj < ch and 0 <= ii < cw and not seen[jj, ii]: st.append((jj, ii))
        out[(out < 0) & ~seen] = 0                              # enclosed holes: eyes, mouths
        if ring:
            big = np.full((ch + 2, cw + 2), -1); big[1:-1, 1:-1] = out; solid = big >= 0; edge = ndi.binary_dilation(solid) & ~solid
            big[edge] = 0; out = big
    return out

def save(idx, path):
    im = Image.new('RGBA', idx.shape[::-1], (0, 0, 0, 0)); px = im.load()
    for j in range(idx.shape[0]):
        for i in range(idx.shape[1]):
            if idx[j, i] >= 0: px[i, j] = tuple(int(v) for v in PAL[idx[j, i]]) + (255,)
    im.save(path)

if __name__ == '__main__':
    for sh in (sys.argv[1:] or NAMES):
        WT[0] = np.array([1.7, 0.8, 0.8]) if sh in TILE else np.array([0.7, 1.4, 1.4])      # terrain: keep lightness, forgive hue (the palette has no peach sand)
        a = np.asarray(Image.open(f'{R}/docs/ref/sheets/{sh}.png').convert('RGB')).astype(int); bg = np.median(a[:6, :6].reshape(-1, 3), 0)
        objs, m = blobs(a, bg, len(NAMES[sh])); objs = order(objs); names = NAMES[sh]
        print(sh, 'found', len(objs), 'expected', len(names))
        d = f'{R}/assets/staging/{sh}'; os.makedirs(d, exist_ok=True)
        meta = {}
        for n, o in zip(names, objs):
            idx = cut(a, m, o, PX[sh], sh in RING, sh in TILE); save(idx, f'{d}/{n}.png')
            meta[n] = {'box': [o[1].start, o[0].start, o[1].stop, o[0].stop], 'size': idx.shape[::-1].__repr__()}
        json.dump(meta, open(f'{d}/_boxes.json', 'w'))
