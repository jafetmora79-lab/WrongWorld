"""Clothes and hair that more than one of them wears, cut to each body."""
import faces
from body import *  # noqa: F403

CREAM = col("eadfc6")


def bordered(cloth, deep, trim, at=0.150, kind="cross", edge=0.108, wide=0.062, tall=0.034, ink=None, much=0.08):
    """A skirt: darker toward the ground, a band along the hem and a row of stitched figures over it."""
    ink = trim if ink is None else ink

    def paint(p, n):
        out = mix(weave(p, cloth, much), deep, 0.45 * step(0.70, 0.10, p[:, 1]))
        a = np.arctan2(p[:, 0], p[:, 2]) * 0.30
        out = mix(out, weave(p, trim, 0.05), (p[:, 1] < edge).astype(float))
        if kind:
            out = mix(out, ink, 0.85 * (row_of(a, p[:, 1], at, tall, wide, kind) | (np.abs(p[:, 1] - edge - 0.014) < 0.0028)))
        return mix(out, trim * 0.6, 0.5 * (np.abs(p[:, 1] - edge + 0.008) < 0.0028))
    return paint


# ---------- the men ----------

def torso(who, w=1.0, d=1.0, box=2.3):
    s = who.sx
    return Loft([[0.90, 0.170 * w, 0.146 * d, 0, 0.006], [1.00, 0.166 * w, 0.144 * d, 0, 0.010], [1.10, 0.5 * (0.170 * w + s - 0.016), 0.150 * d, 0, 0.008], [1.20, s - 0.016, 0.150 * d, 0, 0.002], [1.28, s - 0.018, 0.134], [1.335, s - 0.064, 0.108], [1.375, 0.088, 0.084], [1.40, 0.068, 0.068]], box)


TRUNK = [0.93, 1.0, 1.06, 1.12, 1.18, 1.24, 1.285, 1.32, 1.35, 1.38, 1.40]


def skirt(who, paint, low=0.62, w=1.0, d=1.0, flare=1.36, waves=7, box=2.3, sides=40):
    t = lambda y, k: [y, 0.168 * w * k, 0.146 * d * k, 0, 0.008]
    l = Loft([t(low, flare), t(low * 0.55 + 0.45, 1 + (flare - 1) * 0.62), t(low * 0.2 + 0.79, 1 + (flare - 1) * 0.25), t(1.0, 1.0)], box, fold=lambda a, y: 1 + (0.034 * np.sin(a * waves + 0.5) + 0.018 * np.sin(a * (waves + 4))) * step(0.95, low, y))
    who.add(l.mesh(list(np.linspace(low, 0.99, 7)), sides, top=False, tuck=0.010), paint, who.hem, name="skirt")
    return l


def long_sleeve(who, paint, s=1.0, cuff=None, wide=1.0, puff=0.045, low=0.80):
    crease = lambda a, y: 1 + puff * np.sin(y * 95 + 2 * np.sin(a)) * step(1.24, 1.12, y)
    end = [low, 0.044 * s * wide, 0.048 * s * wide, 0.041, 0.010]
    who.sleeve([end, [0.87, 0.054 * s * wide, 0.058 * s * wide, 0.038, 0.004], [0.97, 0.062 * s * wide, 0.066 * s * wide, 0.034], [1.10, 0.068 * s * wide, 0.072 * s * wide, 0.024], [1.22, 0.076 * s, 0.082 * s, 0.006], [1.305, 0.072 * s, 0.078 * s, -0.016], [1.345, 0.046 * s, 0.050 * s, -0.038], [1.362, 0.012, 0.012, -0.052]], None, crease, 18,
               ys=[low, low + 0.02, 0.87, 0.93, 0.99, 1.05, 1.12, 1.19, 1.26, 1.31, 1.342, 1.360], tuck=0.008, paint=paint)
    if cuff is not None:
        l = Loft([[low - 0.006, 0.050 * s * wide, 0.054 * s * wide, who.sx + 0.041, 0.010], [low + 0.046, 0.054 * s * wide, 0.058 * s * wide, who.sx + 0.039, 0.008]])
        who.add(l.mesh([low - 0.006, low, low + 0.040, low + 0.046], 16, top=False, bottom=False), lambda p, n: mix(weave(p, cuff, 0.05), cuff * 0.6, 0.6 * (np.abs(p[:, 1] - low - 0.034) < 0.003)), who.arm, twin=True, angle=45, name="cuffs")


def rolled_sleeve(who, colour, s=1.0, bracer=None):
    crease = lambda a, y: 1 + 0.045 * np.sin(y * 105 + 2.2 * np.sin(a)) * step(1.24, 1.12, y)
    k = lambda v: v * s
    who.sleeve([[1.372, 0.012, 0.012, -0.055], [1.355, k(0.050), k(0.056), -0.040], [1.315, k(0.078), k(0.082), -0.016], [1.22, k(0.082), k(0.088), 0.008], [1.12, k(0.082), k(0.086), 0.022], [1.060, k(0.070), k(0.072), 0.028], [1.03, k(0.062), k(0.064), 0.030]], colour, crease, 18, ys=[1.03, 1.06, 1.09, 1.12, 1.15, 1.18, 1.22, 1.27, 1.315, 1.345, 1.362, 1.372], paint=lambda p, n: weave(p, colour, 0.05))
    x = who.sx
    roll = Loft([[1.022, k(0.066), k(0.068), x + 0.030], [1.045, k(0.079), k(0.082), x + 0.029], [1.070, k(0.080), k(0.083), x + 0.028], [1.092, k(0.070), k(0.073), x + 0.026]])
    who.add(roll.mesh([1.022, 1.032, 1.058, 1.082, 1.092], 18), lambda p, n: mix(weave(p, colour, 0.05), colour * 0.66, 0.7 * bell(p[:, 1] - 1.058, 0.0035)), who.arm, twin=True, name="roll")
    who.sleeve([[0.79, k(0.034), k(0.038), 0.041, 0.010], [0.90, k(0.045), k(0.048), 0.036, 0.004], [1.0, k(0.053), k(0.056), 0.031], [1.05, k(0.052), k(0.054), 0.029]], None, None, 14, ys=[0.79, 0.86, 0.93, 1.0, 1.05], paint=who.skin, name="forearm")
    who.parts[-1].ao = 0.45
    if bracer is not None:
        l = Loft([[0.825, k(0.048), k(0.051), x + 0.039, 0.008], [0.905, k(0.055), k(0.058), x + 0.036, 0.004]])
        who.add(l.mesh([0.825, 0.832, 0.898, 0.905], 16), lambda p, n: worn(p, bracer), who.arm, twin=True, angle=45, name="bracer")


def belt(who, body, y=0.985, tall=0.046, colour=LEATHER * 0.85, metal=GOLD):
    who.add(body.belt(y, tall, 0.013, 0.004), lambda p, n: worn(p, colour), who.trunk, angle=40, name="belt")
    buckle(who, body, 0.0, y, tall + 0.010, tall + 0.014, who.trunk, 0.020, metal)


def button(who, at, out, r=0.011, colour=GOLD, hold=None):
    p, w = np.asarray(at, float), unit(out)
    who.add(sweep([p - w * 0.004, p + w * 0.004, p + w * 0.007], [r, r, r * 0.6], sides=8, out=Y), colour, hold or who.trunk, angle=40, ao=0.6, name="button")


def vest(who, body, colour, open_=0.42, low=0.90, top=1.345, out=0.010, edge=None, lower=None):
    """Two fronts and a back in one piece, open down the middle."""
    edge = colour * 1.35 if edge is None else edge
    l = body if lower is None else lower
    gap = lambda t: open_ + 0.30 * step(0.55, 1.0, t)

    def paint(p, n):
        a = np.abs(np.arctan2(p[:, 0] / who.sx, p[:, 2] / 0.15))
        t = (p[:, 1] - low) / (top - low)
        rim = np.minimum((a - gap(t)) * 0.16, p[:, 1] - low - 0.012 * 0)
        return mix(worn(p, colour, 0.25), np.clip(edge, 0, 1), 0.9 * (np.abs(rim - 0.010) < 0.0035))
    who.add(l.panel(gap, lambda t: TAU - gap(t), low, top, out, 0.008, 31, 8), paint, who.dress, angle=55, name="vest")


# ---------- the women ----------

def bodice(who, paint, w=1.0):
    s = who.sx / 0.164
    body = Loft([[0.95, 0.118 * w, 0.104 * w, 0, 0.004], [1.00, 0.114 * w, 0.100 * w, 0, 0.005], [1.08, 0.128 * w, 0.116 * w, 0, 0.010], [1.17, 0.146 * (w + s) / 2, 0.134 * w, 0, 0.014], [1.25, 0.150 * s, 0.122 * w, 0, 0.006], [1.315, 0.124 * s, 0.096], [1.355, 0.076, 0.074], [1.385, 0.052, 0.056]])
    who.add(body.mesh([0.95, 1.0, 1.05, 1.10, 1.15, 1.20, 1.25, 1.29, 1.32, 1.35, 1.375], 26), paint, who.trunk, name="bodice")
    return body


def gown(who, paint, w=1.0, flare=1.0, waves=9, apron=False, low=0.050):
    """The long skirt. With an apron it is drawn in underneath, so no step brings it through."""
    under = (lambda a, y: 0.085 * step(0.68, 0.50, np.abs(np.arctan2(np.sin(a), np.cos(a)))) * step(0.95, 0.80, y) * step(0.14, 0.24, y)) if apron else (lambda a, y: 0)
    f = lambda k: w * (1 + (flare - 1) * k)
    l = Loft([[low, 0.318 * f(1), 0.300 * f(1), 0, 0.004], [0.12, 0.306 * f(0.95), 0.288 * f(0.95), 0, 0.004], [0.35, 0.272 * f(0.8), 0.252 * f(0.8), 0, 0.004], [0.62, 0.232 * f(0.5), 0.214 * f(0.5), 0, 0.004], [0.84, 0.186 * f(0.2), 0.170 * f(0.2), 0, 0.004], [0.94, 0.138 * w, 0.124 * w, 0, 0.004], [0.99, 0.115 * w, 0.102 * w, 0, 0.005]],
             fold=lambda a, y: 1 + (0.045 * np.sin(a * waves + 0.8) + 0.018 * np.sin(a * (waves + 6) + 2)) * step(0.95, 0.30, y) - under(a, y))
    drop = (lambda m, n: 0.26 < m[1] < 0.92 and m[2] > 0 and abs(math.atan2(m[0], m[2])) < 0.50) if apron else None
    who.add(l.mesh([low, 0.10, 0.20, 0.34, 0.50, 0.66, 0.80, 0.90, 0.95, 0.985], 46, top=False, tuck=0.012), paint, who.hem, name="skirt", drop=drop)
    return l


def apron(who, l, body, paint, side=0.74, low=0.185, bib=None, round_=0.0):
    flat = Loft(l.rows, fold=lambda a, y: 1.024 + 0.030 * np.sin(a * 5 + 0.4) * step(0.9, 0.35, y) + 0.022 * step(0.95, 0.3, y))
    edge = lambda t: side - 0.10 * t
    who.add(flat.panel(lambda t: -edge(t), edge, lambda u: low + (0.012 + round_) * (2 * u - 1) ** (2 if not round_ else 4), 0.975, 0.002, 0.007, 13, 9), paint, who.hem, angle=60, name="apron",
            drop=lambda m, n: n[0] * m[0] + n[2] * m[2] < -0.05 and m[1] > low + 0.055 + round_ and abs(math.atan2(m[0], m[2])) < side - 0.16)
    if bib:
        who.add(body.panel(lambda t: -bib + 0.03 * t, lambda t: bib - 0.03 * t, 0.985, 1.215, 0.003, 0.007, 9, 6), paint, who.trunk, angle=60, name="bib")
        for x in (-1, 1):
            who.add(body.strap([[x * (bib - 0.08), 1.205], [x * bib, 1.26], [x * 0.95, 1.315], [x * 1.57, 1.333], [x * 2.2, 1.315], [x * 2.6, 1.22], [x * 2.85, 1.10], [x * 2.95, 1.0]], 0.030, 0.006, 0.002, 16), lambda p, n: paint(p + v3(0, 1, 0), n), who.trunk, angle=45, name="strap")


def bow(who, body, colour, y=0.99, size=1.0):
    k = size
    for x in (-1, 1):
        q = body.at(math.pi, y, 0.022)
        who.add(clay(join(0.01, ell(q + v3(x * 0.034, 0.008, -0.006) * k, v3(0.036, 0.021, 0.013) * k, turned(z=x * 14)), lock([q + v3(x * 0.008, 0, 0), q + v3(x * 0.030, -0.075, -0.012) * k, q + v3(x * 0.040, -0.150, -0.030) * k], [0.008, 0.013, 0.015], 0.4, [[0, 0, 1.0]] * 3)), q - v3(0.09, 0.19, 0.07) * k, q + v3(0.09, 0.05, 0.05) * k, 0.0068, 170), lambda p, n: weave(p, colour, 0.04), who.dress, name="bow")


# ---------- round the neck ----------

def scarf(who, colour, coils=2, r=0.030, y=1.372, wide=0.090, ends=((0.45, 0.24),), stripe=None, tone=0.03):
    """Thick coils, one over another, and the ends hanging down in front."""
    fs, a = [], np.linspace(0, TAU, 17)
    for i in range(coils):
        w = wide + 0.012 * (coils - 1 - i)
        fs.append(lock(np.stack([np.sin(a) * w, y - 0.034 * (coils - 1 - i) + 0.012 * np.cos(a + i * 2) - 0.008 * np.cos(a), np.cos(a) * w * 0.96 + 0.004], 1), [r], 0.85, v3(0, y, 0)))
    f = join(0.005, *fs)

    def paint(p, n):
        out = weave(p, colour, tone)
        if stripe is not None:
            s = np.arctan2(p[:, 0], p[:, 2]) * 0.1 + p[:, 1]
            out = mix(out, stripe, 0.85 * (np.abs(np.modf(np.abs(s) / 0.045)[0] - 0.5) < 0.14))
        return mix(out, colour * 0.55, 0.55 * faces.grooves(fs, 0.007)(p)) if len(fs) > 1 else out
    who.add(clay(f, v3(-0.16, y - 0.12, -0.16), v3(0.16, y + 0.07, 0.17), 0.0075, 620), paint, lambda p: {"Neck": 0.5, "Chest": 0.5}, angle=180, form=f, name="scarf")
    for a0, long in ends:
        x, z = math.sin(a0) * wide, math.cos(a0) * wide
        path = curve([[x, y - 0.010, z + 0.012], [x * 1.15, y - 0.075, 0.140], [x * 1.25, y - long * 0.7, 0.168], [x * 1.2, y - long, 0.166]], 8)
        who.add(band(path, [[0, 0.2, 1]] * 8, np.linspace(0.044, 0.062, 8), 0.013), lambda p, n, e=y - long: mix(weave(p, colour, tone), stripe if stripe is not None else colour * 0.7, 0.85 * ((np.abs(p[:, 1] - e - 0.030) < 0.006) | (np.abs(p[:, 1] - e - 0.050) < 0.004))), who.trunk, angle=60, name="scarfend")


def shawl(who, colour, ink, low=1.10, w=1.0, point=0.10, layers=2):
    """A woven wrap, folded over on itself, longest at the back and front."""
    for i in range(layers):
        up = 0.075 * i
        k = 1.0 - 0.02 * i
        s = who.sx / 0.17
        l = Loft([[low - point, 0.262 * w * k * s, 0.190 * w * k, 0, 0.002], [low, 0.256 * w * k * s, 0.186 * w * k, 0, 0.002], [1.21, 0.252 * w * k * s, 0.178 * w * k, 0, 0.002], [1.29, 0.234 * w * k * s, 0.152 * w, 0, -0.002], [1.345, 0.176 * w * s, 0.120 * w, 0, -0.002], [1.392, 0.092, 0.092]], 2.1, fold=lambda a, y: 1 + 0.026 * np.sin(a * 7 + i) * step(1.32, low, y))
        edge = lambda a, up=up: low + up - point * np.abs(np.cos(a)) ** 1.5 * (0.55 if up else 1)

        def paint(p, n, edge=edge, i=i):
            a = np.arctan2(p[:, 0], p[:, 2])
            d = p[:, 1] - edge(a)
            out = mix(weave(p, colour * (1 if i % 2 == 0 else 1.06), 0.10, 0.6), colour * 0.72, 0.4 * step(0.06, 0.0, d))
            out = mix(out, ink, 0.85 * (row_of(a * 0.23, d, 0.052, 0.034, 0.052, "flower") | (np.abs(d - 0.026) < 0.003) | (np.abs(d - 0.079) < 0.0025)))
            return mix(out, CREAM, 0.85 * ((d < 0.015) & (np.abs(np.sin(a * 60)) > 0.45)))      # the fringe
        at = lambda u: -0.24 + u * (TAU + 0.36)
        who.add(l.panel(-0.24, TAU + 0.12, lambda u, e=edge: e(at(u)) + 0.022 * step(0.10, 0.0, u) + 0.022 * step(0.90, 1.0, u), 1.392, 0.010 * i, 0.010, 33, 6, lift=lambda u, t: 0.013 * step(0.86, 0.94, u) - 0.004 * step(0.12, 0.0, u)), paint, lambda p: {"Chest": 1.0} if abs(p[0]) < 0.13 else {"Chest": 0.6, "Arm" + ("L" if p[0] > 0 else "R"): 0.4}, angle=60, name="shawl")


# ---------- hair ----------

def curls(who, colour, r=0.046, n=30, window=None, tris=2100, tone=0.08, more=(), low=-0.50, k=0.010, puff=1.07):
    """Fat round curls all over the skull."""
    i = np.arange(n) + 0.5
    up, turn = 1 - i / n * (1 - low), i * 2.39996
    fs = [faces.mass(who, 1.05)]
    for u, a in zip(up, turn):
        w = math.sqrt(max(1 - u * u, 0))
        fs.append(ell(who.c + v3(w * math.sin(a), u, w * math.cos(a)) * who.skull * puff + v3(0, 0.004, -0.010), v3(r, r * 0.95, r)))
    faces.soft_hair(who, fs + list(more), colour, (-0.25, 1.42, -0.26), (0.25, 1.95, 0.22), tris, k=k, tone=tone, window=window or faces.parted(who, 0.0, 1.722, 0.142, square=3.0))


def back_to(who, spot, rows, r, x0=0.0, k=1.07):
    """Hair combed from the brow back to one place."""
    fs = []
    for x in (-1, 1):
        for az, el in rows:
            fs.append(lock(curve([who.on_head(x * az * 0.9, el, k), who.on_head(x * (az + 0.35), el + 0.16, k + 0.045), who.on_head(x * (az + 1.1), el + 0.10, k + 0.035), spot], 9), [r * 0.7, r * 1.1, r * 1.1, r * 0.6], 0.6, who.c))
    return fs


def bun(at, r):
    return [ell(at, v3(r, r * 0.92, r * 0.88)), lock(np.asarray(at) + np.stack([np.sin(np.linspace(0, TAU, 11)) * r * 0.72, np.cos(np.linspace(0, TAU, 11)) * r * 0.66, np.full(11, -r * 0.42)], 1), [r * 0.40])]


def falling(who, colour, rows, tris=1300, window=None, tone=0.09, top=None, k=0.008, low=1.10, shell=1.07):
    """Long broad locks: rows of [turn round the head, thickness, how low, x at the end, z at the end, wave]."""
    fs = [faces.mass(who, shell)] + list(top or [])
    for x in (-1, 1):
        for az, r, end, ex, ez, wave in rows:
            s, c = math.sin(az), math.cos(az)
            fs.append(lock(curve([who.on_head(x * az * 0.55, 0.95, 1.06), who.on_head(x * az, 0.25, 1.12), who.on_head(x * az, -0.35, 1.17), [x * (0.118 * s + wave), 1.43, 0.125 * c - 0.02], [x * (ex - wave), (1.40 + end) / 2, ez * 0.9], [x * (ex + wave * 0.6), end, ez]], 13), [r * 0.7, r, r * 1.05, r * 0.95, r * 0.9, r * 0.25], 0.62, v3(0, 1.45, -0.01)))
    look = window or faces.parted(who, 0.0, 1.726, 0.138, low=1.10, square=3.0)
    faces.soft_hair(who, fs, colour, (-0.27, low, -0.27), (0.27, 1.90, 0.24), tris, k=k, tone=tone, h=0.0066, window=lambda p: look(p) + 0.8 * np.maximum(1.50 - p[:, 1], 0),
                    hold=lambda p: {"Head": float(step(1.28, 1.46, p[1])), "Chest": 1 - float(step(1.28, 1.46, p[1]))})
