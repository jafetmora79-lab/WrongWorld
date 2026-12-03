"""Generates the placeholder pixel-art set (PNG files in assets/sprites/). Offline only. Artists can replace any file 1:1 (see docs/ASSET_LIST.md)."""
import os, math, random
import numpy as np
from PIL import Image, ImageDraw
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'sprites'); os.makedirs(OUT, exist_ok=True)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
def hx(h): h = h.lstrip('#'); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
def ramp(*c): return [hx(x) for x in c]
def save(name, img): img.save(os.path.join(OUT, name + '.png'))
def pick(v, rp, x, y, dither=0.55):          # v in 0..1 -> ramp colour, Bayer-dithered between steps
    f = max(0, min(0.9999, v)) * (len(rp) - 1); i = int(f); fr = f - i
    return rp[min(len(rp) - 1, i + (1 if fr > (BAYER[y % 4, x % 4] * dither + (1 - dither) * 0.5) else 0))]
def pnoise(rs, size=16, cells=4, oct=2):      # periodic (seamless) value noise
    out = np.zeros((size, size)); amp = 1; tot = 0
    for o in range(oct):
        c = cells * 2 ** o; g = rs.random((c, c)); xs = np.arange(size) * c / size
        ix = xs.astype(int); fx = xs - ix; sm = fx * fx * (3 - 2 * fx)
        a = g[np.ix_(ix % c, ix % c)]; b = g[np.ix_(ix % c, (ix + 1) % c)]; cc = g[np.ix_((ix + 1) % c, ix % c)]; d = g[np.ix_((ix + 1) % c, (ix + 1) % c)]
        sx = sm[None, :]; sy = sm[:, None]
        out += amp * ((a * (1 - sx) + b * sx) * (1 - sy) + (cc * (1 - sx) + d * sx) * sy); tot += amp; amp *= 0.5
    return out / tot
def field_img(w, h, fn, rp, rs=None):         # opaque tile from fn(x,y)->v
    im = Image.new('RGBA', (w, h)); px = im.load()
    for y in range(h):
        for x in range(w): px[x, y] = pick(fn(x, y), rp, x, y) + (255,)
    return im

# ------------------------------------------------------------------ terrain tiles (16x16, seamless, 4 variants each)
DEEP = ramp('#050f24', '#08183a', '#0c2650', '#12386a'); SHAL = ramp('#0d3354', '#124a6c', '#1b6585', '#2a8396', '#4aa3a8')
SAND = ramp('#6f5f3e', '#8a7749', '#a18c58', '#b9a46c', '#cfbb82'); GRS = ramp('#121f15', '#192b1b', '#223922', '#2d4a29', '#3b5d30')
ROCK = ramp('#1d1c22', '#2a2931', '#3a3944', '#4d4b58', '#605e6c')
for v in range(4):
    rs = np.random.default_rng(100 + v)
    n1, n2 = pnoise(rs, 16, 4), pnoise(rs, 16, 2)
    save(f't_deep_{v}', field_img(16, 16, lambda x, y: 0.18 + 0.5 * n1[y, x] + 0.12 * math.sin((y + 3 * n2[y, x] * 6) * math.pi / 4) + (0.35 if n2[y, x] > 0.8 and n1[y, x] > 0.6 else 0), DEEP))
    save(f't_shallow_{v}', field_img(16, 16, lambda x, y: 0.25 + 0.5 * n1[y, x] + 0.1 * math.sin((y * 2 + x + 4 * n2[y, x]) * math.pi / 5), SHAL))
    pebble = rs.random((16, 16)) > 0.93
    save(f't_sand_{v}', field_img(16, 16, lambda x, y: 0.35 + 0.55 * n1[y, x] - (0.35 if pebble[y, x] else 0) + (0.1 if (x + y * 3 + v) % 11 == 0 else 0), SAND))
    blade = rs.random((16, 16)) > 0.86
    save(f't_grass_{v}', field_img(16, 16, lambda x, y: 0.28 + 0.5 * n1[y, x] + 0.12 * n2[y, x] - (0.25 if blade[y, x] else 0) + (0.2 if blade[(y + 1) % 16, x] and not blade[y, x] else 0), GRS))
    crack = pnoise(rs, 16, 3, 3)
    save(f't_rock_{v}', field_img(16, 16, lambda x, y: 0.3 + 0.55 * n1[y, x] - (0.3 if abs(crack[y, x] - 0.5) < 0.035 else 0) + 0.12 * ((16 - x - y) / 16), ROCK))

# ------------------------------------------------------------------ small transparent overlays
def blank(w=16, h=16): return Image.new('RGBA', (w, h), (0, 0, 0, 0))
GR = ramp('#17361c', '#235528', '#357a35', '#4fa047', '#7bc95e')
for lvl, cnt in ((1, 5), (2, 11), (3, 21)):
    for v in range(3):
        rs = random.Random(lvl * 31 + v); im = blank(); px = im.load()
        for k in range(cnt):
            x = rs.randrange(1, 15); y = rs.randrange(4, 16); hgt = rs.randint(2, 3 + lvl); lean = rs.choice((-1, 0, 0, 1))
            for j in range(hgt):
                xx = max(0, min(15, x + (lean if j > hgt // 2 else 0))); yy = y - j
                if 0 <= yy < 16: px[xx, yy] = GR[min(4, 1 + j + (1 if lvl == 3 else 0))] + (255,)
        if lvl == 3:                                  # lush undergrowth fill
            for y in range(9, 16):
                for x in range(16):
                    if rs.random() < 0.45: px[x, y] = GR[rs.randint(0, 2)] + (255,)
        save(f'o_grass{lvl}_{v}', im)
def dots(name, spec, w=16, h=16):
    im = blank(w, h); px = im.load()
    for (x, y, c) in spec: px[x, y] = hx(c) + (255,)
    save(name, im)
def flower(name, petal, centre):
    spec = [(8, 13, '#2f6b2c'), (8, 12, '#2f6b2c'), (8, 11, '#3a7f35'), (7, 10, petal), (9, 10, petal), (8, 9, petal), (8, 11, centre), (8, 10, centre), (5, 12, '#2a5c28'), (5, 11, '#3a7f35'), (4, 10, petal)]
    dots(name, spec)
flower('o_flower_r', '#c23a3a', '#f2d36b'); flower('o_flower_y', '#e8c33b', '#8a5a1a'); flower('o_flower_b', '#7a8cf0', '#f4f0ff')
def mush(name, cap, spot):
    s = []
    for x in range(6, 11): s.append((x, 10, cap))
    for x in range(5, 12): s.append((x, 11, cap))
    s += [(8, 10, spot), (6, 11, spot), (10, 11, spot), (7, 12, '#d8cdb0'), (8, 12, '#e8dfc4'), (7, 13, '#b8ad92'), (8, 13, '#cfc4a8')]
    for x in range(5, 12): s.append((x, 11, cap))
    s += [(4, 14, '#4fa047'), (12, 14, '#357a35')]
    dots(name, s)
mush('o_mush_0', '#a8402f', '#f4e9d0'); mush('o_mush_1', '#6a4fa8', '#d9ccff')
for v in range(2):
    rs = random.Random(7 + v); im = blank(); px = im.load(); BG = ramp('#10301a', '#1a4a25', '#2a6a33', '#46923f', '#78c05a')
    for y in range(6, 15):
        for x in range(3, 14):
            d = ((x - 8) / 5.5) ** 2 + ((y - 11) / 4.2) ** 2
            if d < 1:
                lit = 0.5 + 0.5 * ((8 - x) * 0.06 + (11 - y) * 0.1) + rs.random() * 0.25 - d * 0.2
                px[x, y] = pick(lit, BG, x, y) + (255,)
    for _ in range(4 - v): px[rs.randint(4, 12), rs.randint(8, 12)] = hx('#c23a5a') + (255,)
    save(f'o_bush_{v}', im)
# ash (burned ground) / frost / snow / ice
ASH = ramp('#0b0a0c', '#171518', '#262328', '#3a363c')
for v in range(3):
    rs = np.random.default_rng(900 + v); n = pnoise(rs, 16, 4); im = blank(); px = im.load()
    for y in range(16):
        for x in range(16):
            if n[y, x] > 0.36: px[x, y] = pick((n[y, x] - 0.3) * 1.4, ASH, x, y) + (255,)
    for _ in range(3 + v * 2):
        x, y = rs.integers(1, 15), rs.integers(1, 15)
        px[int(x), int(y)] = hx(['#5a2410', '#8a3512', '#c4520f'][v % 3]) + (255,)
    save(f'o_ash_{v}', im)
SN = ramp('#7da1bf', '#a9c8dd', '#d3e6f1', '#f4f9fc')
for v in range(3):
    rs = np.random.default_rng(1000 + v); im = blank(); px = im.load()
    for _ in range(14):
        x, y = rs.integers(0, 16, 2); px[int(x), int(y)] = hx('#e8f4fb') + (200,)
        if rs.random() < 0.5: px[int(min(15, x + 1)), int(y)] = hx('#b9d6e6') + (200,)
    save(f'o_frost_{v}', im)
for lvl, thr in ((1, 0.55), (2, 0.3)):
    for v in range(3):
        rs = np.random.default_rng(1100 + lvl * 10 + v); n = pnoise(rs, 16, 3, 3); im = blank(); px = im.load()
        for y in range(16):
            for x in range(16):
                if n[y, x] > thr + 0.08:
                    below = n[(y + 1) % 16, x] > thr + 0.08; px[x, y] = pick(0.95 - (0.3 if not below else 0) - (0.15 if n[y, x] < thr + 0.14 else 0) + (0.05 if (x + y) % 3 == 0 else 0), SN, x, y, 0.2) + (255,)
        save(f'o_snow{lvl}_{v}', im)
for v in range(2):
    rs = np.random.default_rng(1200 + v); n = pnoise(rs, 16, 3, 2); im = blank(); px = im.load(); IC = ramp('#5f95b5', '#8fc0da', '#bfe3f2', '#e6f6fc')
    for y in range(16):
        for x in range(16): px[x, y] = pick(0.35 + 0.5 * n[y, x] + 0.12 * math.sin((x - y) * 0.7), IC, x, y) + (255,)
    for _ in range(3):
        x, y = int(rs.integers(1, 15)), int(rs.integers(1, 15))
        for k in range(rs.integers(3, 7)): px[min(15, x + k), min(15, y + (k // 2) * (1 if v else -1) % 16)] = hx('#365f7e') + (255,)
    save(f'o_ice_{v}', im)
# water animation (wave glints) and river currents
for f in range(4):
    for kind in ('wave', 'curh', 'curv'):
        im = blank(); px = im.load(); rs = random.Random(5)
        for k in range(5 if kind == 'wave' else 4):
            x = rs.randrange(0, 12); y = rs.randrange(1, 15); L = rs.randint(2, 4); ph = (f + k) % 4
            for j in range(L):
                a = [60, 140, 220, 140][ph]
                xx, yy = (x + j, y) if kind != 'curv' else (y, x + j)
                if kind == 'curh': xx = (xx + f * 2) % 16
                if kind == 'curv': yy = (yy + f * 2) % 16
                px[xx % 16, yy % 16] = hx('#7fd0e8' if kind != 'wave' else '#5fa8d0') + (a,)
        save(f'o_{kind}_{f}', im)

# ------------------------------------------------------------------ crystals (violet prisms, lit from upper-left)
CR = ramp('#170a33', '#2c1860', '#4a2a96', '#7a4fd8', '#b08cff', '#e9deff')
def prism(im, cx, by, w, h, lean=0, tipw=1):
    d = ImageDraw.Draw(im); px = im.load()
    for y in range(by - h, by + 1):
        t = (y - (by - h)) / max(1, h); half = tipw / 2 + (w / 2 - tipw / 2) * min(1, t * 1.6)
        xl = cx - half + lean * (1 - t); xr = cx + half + lean * (1 - t)
        for x in range(int(math.floor(xl)), int(math.ceil(xr)) + 1):
            if x < xl - 0.01 or x > xr + 0.01 or not (0 <= x < im.width and 0 <= y < im.height): continue
            u = (x - xl) / max(0.5, xr - xl)
            c = CR[5] if (u < 0.12 and t > 0.1) else CR[4] if u < 0.34 else CR[3] if u < 0.62 else CR[2] if u < 0.85 else CR[1]
            if y == by - h or t < 0.08: c = CR[5]
            if y >= by - 0: c = CR[0]
            px[x, y] = c + (255,)
def crystals(name, w, h, spec):
    im = blank(w, h)
    for s in spec: prism(im, *s)
    save(name, im)
for v in range(3):
    o = [0, 1, -1][v]; crystals(f'o_crystal_s_{v}', 16, 16, [(8 + o, 13, 3, 6, 1, 1), (5 + o, 14, 2, 4, -1, 1), (11, 14, 2, 3, 1, 1)])
    crystals(f'o_crystal_m_{v}', 16, 22, [(8, 19, 5, 15 - v, 1, 1), (4 + o, 20, 3, 9, -1, 1), (12, 20, 3, 8, 1, 1), (6, 21, 2, 5, 0, 1)])
for v in range(2):
    crystals(f'o_crystal_l_{v}', 24, 30, [(12, 27, 8, 24 - 3 * v, 1, 2), (5, 28, 5, 15, -2, 1), (19, 28, 5, 14 + v, 2, 1), (9, 28, 3, 9, 0, 1), (16, 28, 3, 10, 1, 1), (2, 29, 2, 6, -1, 1)])
# fire (4 frames, 16x20)
FI = ramp('#5a0e06', '#a8260c', '#e2561a', '#ff9a2a', '#ffd25e', '#fff3c4')
for f in range(4):
    im = blank(16, 20); px = im.load(); rs = random.Random(40 + f)
    for y in range(20):
        t = 1 - y / 19; wd = 6.5 * (t ** 0.55) * (1 - t) ** 0.25 * 2.2
        sway = math.sin(f * 1.6 + y * 0.45) * 1.5 * (1 - t)
        for x in range(16):
            dx = abs(x + 0.5 - 8 - sway)
            if dx < wd / 2:
                core = 1 - dx / max(0.5, wd / 2); heat = core * 0.8 + t * 0.35 + rs.random() * 0.12
                px[x, y] = pick(heat, FI, x, y, 0.4) + (255,)
    save(f'o_fire_{f}', im)

# ------------------------------------------------------------------ trees (24x28) with shading, snow cap and night-glow overlays
LIGHT = np.array([-0.55, -0.7, 0.45]); LIGHT /= np.linalg.norm(LIGHT)
def canopy(name, blobs, rp, seed, trunk, W=24, H=28, tex=0.16, glow_col='#6dffd8'):
    rs = random.Random(seed); z = np.zeros((H, W)); hgt = np.zeros((H, W))
    for (cx, cy, r) in blobs:
        for y in range(H):
            for x in range(W):
                d2 = ((x + 0.5 - cx) / r) ** 2 + ((y + 0.5 - cy) / (r * 0.92)) ** 2
                if d2 < 1:
                    hh = math.sqrt(1 - d2) * r + (cy * 0.04)
                    if hh > hgt[y, x]: hgt[y, x] = hh
    im = blank(W, H); px = im.load(); snow = blank(W, H); sp = snow.load(); glow = blank(W, H); gp = glow.load()
    # shadow + trunk
    for y in range(H - 6, H):
        for x in range(W):
            if ((x - 12) / 8.5) ** 2 + ((y - (H - 3)) / 2.4) ** 2 < 1: px[x, y] = (6, 12, 8, 120)
    tx = trunk
    for y in range(H - 11, H - 2):
        for x in range(tx - 1, tx + 2): px[x, y] = pick(0.25 + 0.2 * (1 - (x - tx + 1) / 2) + rs.random() * 0.1, ramp('#1a120c', '#2c1e13', '#473021', '#62432c'), x, y) + (255,)
    for y in range(H):
        for x in range(W):
            if hgt[y, x] <= 0: continue
            gx = (hgt[y, x + 1] if x + 1 < W else 0) - (hgt[y, x - 1] if x > 0 else 0); gy = (hgt[y + 1, x] if y + 1 < H else 0) - (hgt[y - 1, x] if y > 0 else 0)
            nrm = np.array([-gx, -gy, 2.0]); nrm /= np.linalg.norm(nrm); lit = float(nrm @ LIGHT)
            clump = (rs.random() - 0.5) * tex + (0.12 if (x * 7 + y * 13) % 5 == 0 else 0)
            v = 0.5 + 0.6 * lit + clump - 0.18 * (y / H)
            px[x, y] = pick(v, rp, x, y, 0.5) + (255,)
            if nrm[1] < -0.1 and hgt[y, x] > 0 and lit > 0.15: sp[x, y] = hx('#eef7fc') + (255,) if lit > 0.35 else hx('#b4d2e4') + (255,)
            if v > 0.8 and rs.random() < 0.16: gp[x, y] = hx(glow_col) + (255,)
    save(name, im); save(name.replace('s_tree', 's_treesnow'), snow); save(name.replace('s_tree', 's_treeglow'), glow)
G1 = ramp('#061510', '#0a2315', '#10351d', '#184a26', '#236833', '#378a42'); G2 = ramp('#08171a', '#0d2a24', '#143d31', '#1d5640', '#2b7650', '#46995e'); G3 = ramp('#0a140e', '#11221a', '#193220', '#244627', '#336038', '#4c8244')
canopy('s_tree_0', [(12, 10, 8.5), (6.5, 13.5, 5.5), (17.5, 13.5, 5.5), (12, 5.5, 5), (9, 16, 5), (15.5, 16, 5)], G1, 1, 12)
canopy('s_tree_1', [(12, 11, 9), (7, 15, 6), (17, 15, 6), (12, 17, 6)], G3, 2, 12)
canopy('s_tree_2', [(12, 11, 8), (5.5, 12.5, 4.5), (18.5, 12.5, 4.5), (12, 4.5, 4.6), (8.5, 17, 5), (16, 17, 5)], G2, 3, 11)
canopy('s_tree_3', [(12, 9, 7), (7, 12, 5), (17, 12, 5), (12, 15, 7.5)], ramp('#090f18', '#0e1b25', '#142b36', '#1c4048', '#285d5e', '#3f8680'), 4, 12, glow_col='#9dfff0')
# pine
def pine(name, seed):
    rs = random.Random(seed); W, H = 24, 28; im = blank(W, H); px = im.load(); P = ramp('#06160f', '#0c2619', '#133a25', '#1c5434', '#2b7447'); snow = blank(W, H); sp = snow.load(); glow = blank(W, H); gp = glow.load()
    for y in range(H - 6, H):
        for x in range(W):
            if ((x - 12) / 7) ** 2 + ((y - (H - 3)) / 2.2) ** 2 < 1: px[x, y] = (6, 12, 8, 120)
    for y in range(H - 8, H - 2):
        for x in (11, 12): px[x, y] = hx('#33231a') + (255,)
    for tier, (top, bot, half) in enumerate(((1, 11, 6), (7, 17, 8), (13, 23, 10))):
        for y in range(top, bot + 1):
            t = (y - top) / (bot - top); hw = 0.7 + half * t + (rs.random() - 0.5) * 1.6 * (0.3 + t)
            for x in range(int(12 - hw), int(12 + hw) + 1):
                if 0 <= x < W:
                    u = (x - (12 - hw)) / max(1, 2 * hw); lit = 1 - u - 0.25 * t
                    px[x, y] = pick(0.35 + 0.55 * lit + (rs.random() - 0.5) * 0.18 - (0.12 if y > bot - 2 else 0), P, x, y, 0.5) + (255,)
                    if u < 0.55 and t < 0.45: sp[x, y] = hx('#eef7fc') + (255,)
                    if rs.random() < 0.03 and lit > 0.3: gp[x, y] = hx('#6dffd8') + (255,)
    save(name, im); save(name.replace('s_tree', 's_treesnow'), snow); save(name.replace('s_tree', 's_treeglow'), glow)
pine('s_tree_4', 5)
# burnt trunk (after fire, before regrowth)
im = blank(24, 28); px = im.load()
for y in range(H := 28 - 14, 28 - 2):
    for x in range(10, 14): px[x, y] = pick(0.2 + 0.15 * ((x - 10) == 0) + random.random() * 0.1, ramp('#0a0809', '#171214', '#26201f', '#3a302c'), x, y) + (255,)
px[11, 12] = hx('#e2561a') + (255,); px[13, 14] = hx('#a8260c') + (255,)
for x in range(4, 20): px[x, 26] = (5, 5, 5, 90)
save('s_stump', im)
# ------------------------------------------------------------------ mountains (24x24) + snowcap overlay
for v in range(4):
    rs = np.random.default_rng(300 + v); W, H = 24, 24; hgtf = np.zeros((H, W)); n = pnoise(rs, 24, 4, 3) if False else None
    peak = 12 + [-2, 1, 3, -4][v]; ph = 19 + [0, 2, -3, 3][v]; sec = [(5, 14), (19, 12)][v % 2]
    for y in range(H):
        for x in range(W):
            a = max(0, ph - abs(x - peak) * 1.55); b = max(0, 12 - abs(x - sec[0]) * 1.3) if v % 2 == 0 else max(0, 11 - abs(x - 18) * 1.3); c = max(0, 9 - abs(x - 19) * 1.1)
            hgtf[y, x] = max(a, b, c) + (rs.random() - 0.5) * 0.9
    im = blank(W, H); px = im.load(); sn = blank(W, H); sp = sn.load(); MR = ramp('#15141b', '#23222b', '#34333f', '#4a4857', '#68667a', '#8d8ba0')
    for x in range(W):
        top = H - 3 - hgtf[:, x].max() if False else None
    for x in range(W):
        col = hgtf[0, x]
        for y in range(H):
            pass
    prof = [hgtf[0, x] for x in range(W)]
    for x in range(W):
        topy = int(round(H - 4 - prof[x]))
        for y in range(max(0, topy), H - 2):
            dh_l = (prof[x - 1] if x > 0 else 0) - prof[x]; dh_r = (prof[x + 1] if x < W - 1 else 0) - prof[x]; slope = (dh_l - dh_r)       # >0: faces left/light
            depth = (y - topy) / max(1, (H - 2 - topy)); strata = 0.07 * math.sin(y * 1.7 + x * 0.35)
            lit = 0.52 + 0.28 * max(-1, min(1, slope)) - 0.22 * depth + strata + (rs.random() - 0.5) * 0.14
            px[x, y] = pick(lit, MR, x, y, 0.55) + (255,)
            if y - topy < 1 + 4 * max(0, (prof[x] - 11) / 9) and prof[x] > 9: sp[x, y] = pick(0.78 + 0.2 * max(-1, min(1, slope)) - 0.1 * (y - topy) / 5, ramp('#8aa8c4', '#bcd3e4', '#e2eff7', '#fbfdff'), x, y, 0.3) + (255,)
    for y in range(H - 3, H - 1):
        for x in range(2, W - 2): 
            if px[x, y][3] == 0: px[x, y] = (6, 6, 10, 100)
    save(f's_mount_{v}', im); save(f's_mountsnow_{v}', sn)
