"""Animates the whole-body creature forms (assets/staging/creatures_*) into idle/walk frames and bakes a few palette-swap variants.
Motion is by shearing / shifting the sprite's own pixels (legs swing, bodies bob, wings and tails shear, tentacles ripple); nothing is redrawn.
Output: assets/sprites/cr_<form>_idle_0..1, cr_<form>_walk_0..3 (+ cr_<form>__<ramp>_... for variants).  python tools/animate_forms.py"""
import os, glob, math, json
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
import cut_sheets as C
R = C.R
OUT = f'{R}/assets/sprites'
PADX, PADT, PADB = 3, 3, 1
KIND = {}
for n in 'g_sand g_moss g_red g_golem g_flower g_bone g_crystal g_glow s_snow s_night s_lava s_desert s_thorn s_ribbed s_crystal s_blood c_beetle c_glowbeetle c_crab gh_ghoul gl_golem gl_mammoth t_turtle'.split(): KIND[n] = 'walk'
for n in 'f_bird f_phoenix f_firebird'.split(): KIND[n] = 'fly'
for n in 'sw_ice sw_swamp'.split(): KIND[n] = 'swim'
for n in 'j_jelly'.split(): KIND[n] = 'jelly'
for n in 'b_blob w_plant c_snail'.split(): KIND[n] = 'bounce'
SWAPS = {  # form -> {variant: {palette index: palette index}}
    'b_blob': {'rose': {13: 25, 14: 24, 15: 26, 16: 26}, 'violet': {13: 27, 14: 28, 15: 29, 16: 30}},
    'g_sand': {'snow': {17: 5, 18: 5, 19: 2, 20: 3, 21: 4, 23: 5}},
}

def load(path):
    a = np.asarray(Image.open(path).convert('RGBA')); h, w = a.shape[:2]
    c = np.zeros((h + PADT + PADB, w + 2 * PADX, 4), np.uint8); c[PADT:PADT + h, PADX:PADX + w] = a; return c

def swap(a, mp):
    out = a.copy(); m = a[..., 3] > 0; idx = C.snap(a[..., :3].astype(float))
    for src, dst in mp.items(): out[m & (idx == src)] = list(C.PAL[dst]) + [255]
    return out

def layer(a, mask): ys, xs = np.where(mask); return ys, xs, a[ys, xs]
def paint(cv, L, dx=0, dy=0):
    ys, xs, cols = L; ny, nx = ys + dy, xs + dx; ok = (ny >= 0) & (ny < cv.shape[0]) & (nx >= 0) & (nx < cv.shape[1]); cv[ny[ok], nx[ok]] = cols[ok]
def shear_x(a, mask, fn):          # each column moves vertically by fn(x); used for wings, tails, swimming
    cv = np.zeros_like(a)
    for x in range(a.shape[1]):
        d = int(round(fn(x))); col = np.where(mask[:, x])[0]; ny = col + d; ok = (ny >= 0) & (ny < a.shape[0]); cv[ny[ok], x] = a[col[ok], x]
    return cv
def shear_y(a, mask, fn):          # each row moves sideways by fn(y); used for tentacles
    cv = np.zeros_like(a)
    for y in range(a.shape[0]):
        d = int(round(fn(y))); row = np.where(mask[y])[0]; nx = row + d; ok = (nx >= 0) & (nx < a.shape[1]); cv[y, nx[ok]] = a[y, row[ok]]
    return cv
def lift_upper(a, mid, dy):       # chest/back rises: rows above `mid` move up by dy, the gap is filled from below
    cv = a.copy()
    if dy == 0: return cv
    up = a.copy(); up[mid + 1:] = 0; lo = a.copy(); lo[:mid + 1] = 0
    cv = np.zeros_like(a); cv[:] = lo
    sh = np.zeros_like(a); sh[:a.shape[0] + dy] = up[-dy:] if dy < 0 else up[:a.shape[0]]
    m = sh[..., 3] > 0; cv[m] = sh[m]
    for k in range(abs(dy)):
        r = mid - k
        for x in range(a.shape[1]):
            if cv[r, x, 3] == 0 and cv[r + 1, x, 3] > 0 and a[mid, x, 3] > 0: cv[r, x] = cv[r + 1, x]
    return cv
def stance(p, A):
    p %= 1.0
    if p < 0.55: return round(A * (1 - 2 * p / 0.55)), 0
    u = (p - 0.55) / 0.45; return round(A * (-1 + 2 * u)), round(2 * math.sin(math.pi * u))

def legs_of(a):
    m = a[..., 3] > 0; ys = np.where(m.any(1))[0]; ground = ys.max(); top0 = ys.min(); H = ground - top0 + 1
    zone = 0
    for y in range(ground, top0, -1):
        runs = int(((m[y, 1:] & ~m[y, :-1]).sum()) + m[y, 0])
        if runs >= 2 and zone < H * 0.5: zone += 1
        else: break
    if zone < 3: return None
    top = ground - zone + 1; zm = np.zeros_like(m); zm[top:ground + 1] = m[top:ground + 1]
    lab, n = ndi.label(zm, structure=np.ones((3, 3))); comps = []
    for i in range(1, n + 1):
        cm = lab == i
        if cm.sum() >= 4: comps.append((np.where(cm)[1].min(), cm))
    comps.sort(key=lambda t: t[0])
    return (top, ground, [c for _, c in comps]) if len(comps) >= 2 else None

def frames(a, kind):
    m = a[..., 3] > 0; H, W = m.shape; ys = np.where(m.any(1))[0]; ground = ys.max(); out = {'idle': [], 'walk': []}
    if kind == 'walk':
        lg = legs_of(a)
        if lg is None: kind = 'bounce'
    if kind == 'walk':
        top, ground, comps = lg; A = 3 if W > 42 else 2
        legm = np.zeros_like(m)
        for c in comps: legm |= c
        body = m & ~legm; body[top:] |= (m & ~legm)[top:]
        bodyL = layer(a, body); mid = int(top * 0.55) + 2
        def mk(ph=None, dy=0, br=0):
            cv = np.zeros_like(a)
            if ph is not None:
                for gi, c in enumerate(comps):
                    fd, lift = stance(ph + (0 if gi % 2 == 0 else 0.5), A)
                    cl = layer(a, c); ys_, xs_, cols = cl; t = (ys_ - top) / max(1, ground - top); nx = xs_ + np.round(fd * t ** 1.3).astype(int); keep = ys_ <= ground - lift
                    paint(cv, (ys_[keep], nx[keep], cols[keep]), 0, dy)
            else: paint(cv, layer(a, legm), 0, 0)
            b = np.zeros_like(a); paint(b, bodyL, 0, dy)
            if br: b = lift_upper(b, mid + dy, -1)
            mk_ = b[..., 3] > 0; cv[mk_] = b[mk_]; return cv
        out['idle'] = [mk(), mk(br=1)]
        for k in range(4):
            p = k / 4; s1, s2 = stance(p, A), stance(p + 0.5, A); out['walk'].append(mk(ph=p, dy=1 if abs(s1[0] - s2[0]) >= A * 1.5 else 0))
        return out
    if kind == 'fly':
        xp = int(W * 0.5); amp = [0, -2, -3, -1]
        fl = lambda s: (lambda x: s * max(0, xp - x) / xp * 1.0)
        mk = lambda s, dy: np.roll(shear_x(a, m, fl(s)), dy, 0)
        out['idle'] = [mk(0, 0), mk(-2, -1)]; out['walk'] = [mk(amp[k], [0, -1, 0, 1][k]) for k in range(4)]; return out
    if kind == 'swim':
        tx = int(W * 0.55)
        mk = lambda ph, amp: shear_x(a, m, lambda x: amp * max(0, (tx - x)) / tx * math.sin(ph - x * 0.35))
        out['idle'] = [mk(2 * math.pi * k / 2, 1.2) for k in range(2)]; out['walk'] = [mk(2 * math.pi * k / 4, 1.8) for k in range(4)]; return out
    if kind == 'jelly':
        sp = int(H * 0.45)
        mk = lambda ph, dy, amp: np.roll(shear_y(a, m, lambda y: amp * max(0, y - sp) / (H - sp) * math.sin(ph - y * 0.5)), dy, 0)
        out['idle'] = [mk(math.pi * k, 0, 1.2) for k in range(2)]; out['walk'] = [mk(2 * math.pi * k / 4, [0, -2, -3, -1][k], 1.6) for k in range(4)]; return out
    # bounce: blob, plant, snail
    top0 = ys.min(); mid = (top0 + ground) // 2
    mk = lambda dy, br: lift_upper(np.roll(a, dy, 0), mid + dy, -br) if br else np.roll(a, dy, 0)
    out['idle'] = [mk(0, 0), mk(0, 1)]; out['walk'] = [mk(d, b) for d, b in ((0, 0), (-2, 1), (-3, 0), (-1, 1))]; return out

def save(a, path): Image.fromarray(a, 'RGBA').save(path)
if __name__ == '__main__':
    n = 0
    for f in sorted(glob.glob(f'{R}/assets/staging/creatures_*/*.png')):
        form = os.path.basename(f)[:-4]; base = load(f); fr = frames(base, KIND[form])
        variants = [('', base)] + [('__' + v, swap(base, mp)) for v, mp in SWAPS.get(form, {}).items()]
        for suf, art in variants:
            fr2 = fr if suf == '' else frames(art, KIND[form])
            for anim, lst in fr2.items():
                for k, im in enumerate(lst): save(im, f'{OUT}/cr_{form}{suf}_{anim}_{k}.png'); n += 1
    print(n, 'frames'); os.system(f'python {R}/tools/pack_atlas.py')
