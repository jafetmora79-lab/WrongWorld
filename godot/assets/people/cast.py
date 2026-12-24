"""Who they are. Each one is his own shape first, and only then his own clothes."""
import faces
from body import *  # noqa: F403


def cap(who, k=1.07, brow=1.70, back=(0, 0, -0.012), face=(0.128, 0.150, 0.13)):
    """The mass of the hair, cut away from the face."""
    return cut(0.012, ell(who.c + v3(*back), who.skull * k), ell(v3(0, brow - face[1], 0.135), v3(*face)))


def beard_hold(top, low):
    def hold(p):
        w = float(step(top, low, p[1])) if top < low else float(1 - step(low, top, p[1]))
        return {"Head": 1 - w, "Beard": w}
    return hold


def full_beard(who, colour, low=1.385, wide=1.0, out=1.0, n=13, tris=1100, tash=0.018, pointed=0.5):
    """Locks fanned round the jaw, and a moustache over them."""
    rng = np.random.default_rng(3)
    c = v3(0, 1.525, 0.030)
    fs = [ell(v3(0, 1.500, 0.046), v3(0.116 * wide, 0.066, 0.098 * out))]
    for i in range(n):
        a = (i / (n - 1) * 2 - 1) * 1.55
        front = math.cos(a * 0.8)
        top = c + v3(math.sin(a) * 0.116 * wide, 0.052 - 0.030 * front, math.cos(a) * 0.112 * out)
        mid = c + v3(math.sin(a) * 0.122 * wide, -0.035, math.cos(a) * 0.126 * out)
        end = v3(math.sin(a) * 0.080 * wide * (1.15 - pointed * front), low + (1 - front) * 0.085 + rng.uniform(-0.008, 0.008), 0.040 + math.cos(a) * 0.092 * out)
        fs.append(lock(curve([top, mid, end], 6), [0.018, 0.027, 0.022, 0.006], 0.62, c))
    f = cut(0.008, join(0.0065, *fs), ell(v3(0, who.mouth[1] - 0.002, 0.17), v3(0.022, 0.008, 0.06)))
    z = who.mouth_z
    for x in (-1, 1):
        f = join(0.005, f, lock(curve([[x * 0.003, 1.553, z + 0.012], [x * 0.034, 1.549, z + 0.010], [x * 0.066, 1.528, z - 0.016]], 6), [tash * 0.8, tash, tash * 0.62, 0.004], 0.8, who.c))
    who.add(clay(f, v3(-0.17, low - 0.03, -0.08), v3(0.17, 1.63, 0.23), 0.0062, tris), who.strands(colour), beard_hold(1.50, 1.38), fine=1.2, angle=70, name="beard")


def collar(who, colour=LINEN, gap=0.40, r=0.078, y=1.352, tall=0.058, flare=0.030, point=0.0):
    l = Loft([[y - 0.02, r * 1.10, r * 1.05, 0, 0.004], [y + tall, r * 0.92, r * 0.90, 0, 0.004]])
    who.add(l.panel(gap, TAU - gap, lambda u: y - point * (np.abs(u - 0.5) * 2) ** 8, y + tall, 0.0, 0.007, 22, 4, lambda u, t: (1 - t) ** 1.5 * flare), lambda p, n: weave(p, colour, 0.04), lambda p: {"Neck": 0.4, "Chest": 0.6}, angle=60, name="collar")


def lacing(who, l, y0, y1, n, colour=GOLD, wide=0.020, out=0.004):
    for i in range(n):
        y = y0 + (y1 - y0) * i / max(n - 1, 1)
        for s in (-1, 1):
            q = l.at(np.linspace(-0.11, 0.11, 4) * s, np.linspace(y - wide * 0.55, y + wide * 0.55, 4), out)
            who.add(band(q, unit(q - v3(0, y, 0)), 0.0065, 0.0045), colour, who.trunk, ao=0.7, angle=40, name="lace")


# ---------- the farmer: broad, planted, sun on his hat ----------

def farmer():
    who = Body("farmer", "e9ad84", big=1.15, down=0.040, shoulder=0.222, head=(0.146, 0.160, 0.146))
    green, moss, hair, straw = col("6d8a45"), col("4f6b33"), "4d2c1b", col("e3b557")
    who.face(jaw=(0.118, 0.102, 0.112), cheek=0.056, nose=(0.027, 0.034, 0.002))
    who.eyes("4a2d1a")
    who.brows(hair, thick=0.0105)
    who.speak()
    who.neck(0.066)
    full_beard(who, hair, low=1.392)
    who.hair(hair, [cap(who, 1.055, 1.715)] + [lock([who.on_head(x * 1.38, 0.18, 1.02), who.on_head(x * 1.36, -0.25, 1.03), who.on_head(x * 1.25, -0.62, 0.99)], [0.022, 0.020, 0.010], 0.6, who.c) for x in (-1, 1)],
             (-0.19, 1.47, -0.2), (0.19, 1.83, 0.17), 700)
    # the hat
    tip = turned(x=-5, z=2)
    top = v3(0, 1.728, -0.006)
    a = np.arange(32) * TAU / 32
    rs = [0.120, 0.160, 0.205, 0.250, 0.292, 0.302]
    wave = lambda r: 0.012 * np.sin(a * 2 + 0.6) * (r / 0.3) ** 2 + 0.006 * np.sin(a * 5) * (r / 0.3) ** 3 - 0.10 * np.maximum(r - 0.16, 0) + 0.55 * np.maximum(r - 0.16, 0) ** 2
    up = [np.stack([np.sin(a) * r * 1.03, wave(r) + 0.006, np.cos(a) * r], 1) for r in rs]
    dn = [np.stack([np.sin(a) * r * 1.03, wave(r) - 0.007, np.cos(a) * r], 1) for r in rs[::-1]]
    dn[0][:, 1] += 0.004
    v = np.vstack(up + dn)

    def plaited(p, n):
        q = (p - top) @ tip
        r, t = np.hypot(q[:, 0], q[:, 2]), np.arctan2(q[:, 0], q[:, 2])
        crown = q[:, 1] > 0.02
        ring = np.where(crown, q[:, 1], r) / 0.0165
        out = tiled(straw, p) * (0.80 + 0.26 * np.sqrt(np.abs(np.sin(ring * math.pi))))[:, None]
        s = noise(np.stack([t * 38, np.floor(ring) * 7.0, ring * 0], 1))
        out = mix(out, straw * v3(0.70, 0.62, 0.42), 0.55 * step(0.55, 0.8, s))
        return mix(out, col("f7d98a"), 0.45 * step(0.62, 0.85, noise(np.stack([t * 30 + 9, np.floor(ring) * 5.0, ring * 0], 1))))
    who.add((v @ tip.T + top, fix(v, grid_faces(12, 32))), plaited, who.one("Head"), angle=60, fine=0.9, name="brim")
    crown = Loft([[0.0, 0.158, 0.160], [0.05, 0.152, 0.154], [0.105, 0.138, 0.140], [0.128, 0.120, 0.120], [0.134, 0.060, 0.060]], fold=lambda a, y: 1 + 0.018 * np.sin(a * 2 + 1) * step(0.04, 0.12, y))
    v, f = crown.mesh([0.0, 0.045, 0.10, 0.122, 0.133], 24, bottom=False)
    who.add((v @ tip.T + top, f), plaited, who.one("Head"), angle=60, name="crown")
    v, f = crown.belt(0.026, 0.034, 0.007, sides=24)
    who.add((v @ tip.T + top, f), lambda p, n: worn(p, col("6b4526")), who.one("Head"), angle=40, name="band")
    # his shirt, the long vest over it
    body = Loft([[0.90, 0.180, 0.150, 0, 0.006], [1.00, 0.176, 0.148, 0, 0.010], [1.10, 0.190, 0.152, 0, 0.008], [1.20, 0.206, 0.152, 0, 0.002], [1.28, 0.204, 0.136], [1.335, 0.158, 0.110], [1.375, 0.092, 0.086], [1.40, 0.070, 0.070]], 2.3)

    def front(p, n):
        out = weave(p, green, 0.09)
        d = np.abs(p[:, 0]) - 0.050 * step(1.17, 1.38, p[:, 1])
        out = mix(out, weave(p, LINEN, 0.04), ((d < 0) & (p[:, 2] > 0)).astype(float))
        out = mix(out, col("a7b35c"), 0.9 * ((np.abs(d - 0.004) < 0.0045) & (p[:, 2] > 0) & (p[:, 1] > 1.0)))
        return mix(out, moss, 0.35 * step(1.10, 1.0, p[:, 1]))
    who.add(body.mesh([0.93, 1.0, 1.06, 1.12, 1.18, 1.24, 1.285, 1.32, 1.35, 1.38, 1.40], 28), front, who.trunk, name="vest")
    lacing(who, body, 1.10, 1.19, 3)
    skirt = Loft([[0.625, 0.236, 0.206, 0, 0.008], [0.74, 0.222, 0.190, 0, 0.008], [0.86, 0.200, 0.168, 0, 0.008], [0.97, 0.178, 0.150, 0, 0.010], [1.0, 0.174, 0.146, 0, 0.010]], 2.3,
                 fold=lambda a, y: 1 + (0.034 * np.sin(a * 7 + 0.5) + 0.018 * np.sin(a * 11)) * step(0.95, 0.62, y) - 0.05 * bell(np.angle(np.exp(1j * a)), 0.10) * step(0.90, 0.66, y))

    def hem(p, n):
        out = weave(p, green, 0.09)
        out = mix(out, moss, 0.45 * step(0.80, 0.62, p[:, 1]))
        slit = np.abs(p[:, 0]) * (p[:, 2] > 0) + 9 * (p[:, 2] <= 0)
        trim = (np.abs(p[:, 1] - 0.647) < 0.0055) | ((np.abs(slit - 0.017) < 0.0050) & (p[:, 1] < 0.90) & (p[:, 1] > 0.645))
        out = mix(out, col("c9b04f"), 0.92 * trim)
        return mix(out, green * 0.30, 0.9 * bell(slit, 0.005))
    who.add(skirt.mesh([0.625, 0.70, 0.78, 0.86, 0.94, 0.99], 40, top=False, tuck=0.010), hem, who.hem, name="skirt")
    collar(who, gap=0.42, r=0.086, point=0.016)
    for x in (-1, 1):
        who.add(body.strap([[x * 0.62, 0.985], [x * 0.66, 1.12], [x * 0.78, 1.24], [x * 1.05, 1.325], [x * 1.57, 1.352], [x * 2.10, 1.325], [x * 2.40, 1.22], [x * 2.52, 1.10], [x * 2.55, 0.985]], 0.034, 0.008, 0.002, 18), lambda p, n: worn(p, LEATHER), who.trunk, angle=45, name="brace")
    who.add(body.belt(0.985, 0.050, 0.014, 0.002), lambda p, n: worn(p, LEATHER * 0.85), who.trunk, angle=40, name="belt")
    buckle(who, body, 0.0, 0.985, 0.060, 0.066, who.trunk, 0.018)
    pouch(who, v3(-0.176, 0.905, 0.118), (0.100, 0.118, 0.052), -48, "7a4a2b", who.one("Hips"))
    pouch(who, v3(0.196, 0.932, 0.086), (0.064, 0.074, 0.040), 60, "6b4026", who.one("Hips"))
    # arms
    crease = lambda a, y: 1 + 0.045 * np.sin(y * 105 + 2.2 * np.sin(a)) * step(1.24, 1.12, y)
    who.sleeve([[1.372, 0.012, 0.012, -0.055], [1.355, 0.052, 0.058, -0.040], [1.315, 0.082, 0.086, -0.016], [1.22, 0.086, 0.092, 0.008], [1.12, 0.086, 0.090, 0.022], [1.060, 0.074, 0.076, 0.028], [1.03, 0.066, 0.068, 0.030]], LINEN, crease, 18, ys=[1.03, 1.06, 1.09, 1.12, 1.15, 1.18, 1.22, 1.27, 1.315, 1.345, 1.362, 1.372], paint=lambda p, n: weave(p, LINEN, 0.05))
    roll = Loft([[1.022, 0.070, 0.072, who.sx + 0.030], [1.045, 0.083, 0.086, who.sx + 0.029], [1.070, 0.084, 0.087, who.sx + 0.028], [1.092, 0.074, 0.077, who.sx + 0.026]])
    who.add(roll.mesh([1.022, 1.032, 1.058, 1.082, 1.092], 18), lambda p, n: mix(weave(p, LINEN, 0.05), LINEN * 0.66, 0.7 * bell(p[:, 1] - 1.058, 0.0035)), who.arm, twin=True, name="roll")
    who.sleeve([[0.79, 0.036, 0.040, 0.041, 0.010], [0.90, 0.047, 0.050, 0.036, 0.004], [1.0, 0.055, 0.058, 0.031], [1.05, 0.054, 0.056, 0.029]], who.skin, None, 14, ys=[0.79, 0.86, 0.93, 1.0, 1.05], name="forearm")
    brace = Loft([[0.825, 0.050, 0.053, who.sx + 0.039, 0.008], [0.905, 0.057, 0.060, who.sx + 0.036, 0.004]])
    who.add(brace.mesh([0.825, 0.832, 0.898, 0.905], 16), lambda p, n: mix(worn(p, LEATHER * 0.8), LEATHER * 0.4, 0.8 * (np.abs(np.abs(p[:, 1] - 0.865) - 0.022) < 0.003)), who.arm, twin=True, angle=45, name="bracer")
    who.hand(size=1.16)
    who.trousers("45301f", 0.086)
    who.boots("80502f", 1.12, tall=0.375, shaft=0.078)
    return who


# ---------- the lady with the basket: round, warm, quick ----------

def basket_lady(face="b"):
    """`face`: a, b or c, three ways to draw her; see faces.py."""
    who = Body("basket_lady_" + face, "f2c4a2", big=1.06, down=0.030, shoulder=0.164, eye=(0.054, 1.606, 0.020), mouth_y=1.533, blush=0.42)
    who.short = False
    blue, deep = col("3f6b8f"), col("27465f")
    faces.FACES[face](who)
    who.skin = who.lid_colours[0]
    who.neck(0.049, soft=True)
    body = Loft([[0.95, 0.118, 0.104, 0, 0.004], [1.00, 0.114, 0.100, 0, 0.005], [1.08, 0.128, 0.116, 0, 0.010], [1.17, 0.146, 0.134, 0, 0.014], [1.25, 0.150, 0.122, 0, 0.006], [1.315, 0.124, 0.096], [1.355, 0.076, 0.074], [1.385, 0.052, 0.056]])
    who.add(body.mesh([0.95, 1.0, 1.05, 1.10, 1.15, 1.20, 1.25, 1.29, 1.32, 1.35, 1.375], 26), lambda p, n: weave(p, blue, 0.08), who.trunk, name="bodice")
    # drawn in under the apron, so no step brings it through
    flute = lambda a, y: 1 + (0.045 * np.sin(a * 9 + 0.8) + 0.018 * np.sin(a * 15 + 2)) * step(0.95, 0.30, y) - 0.085 * step(0.68, 0.50, np.abs(np.arctan2(np.sin(a), np.cos(a)))) * step(0.95, 0.80, y) * step(0.14, 0.24, y)
    skirt = Loft([[0.050, 0.318, 0.300, 0, 0.004], [0.12, 0.306, 0.288, 0, 0.004], [0.35, 0.272, 0.252, 0, 0.004], [0.62, 0.232, 0.214, 0, 0.004], [0.84, 0.186, 0.170, 0, 0.004], [0.94, 0.138, 0.124, 0, 0.004], [0.99, 0.115, 0.102, 0, 0.005]], fold=flute)

    def cloth(p, n):
        out = mix(weave(p, blue, 0.08), deep, 0.45 * step(0.70, 0.10, p[:, 1]))
        a = np.arctan2(p[:, 0], p[:, 2]) * 0.30
        gold = p[:, 1] < 0.108
        out = mix(out, weave(p, col("dba437"), 0.06), gold.astype(float))
        out = mix(out, col("dba437"), 0.8 * (row_of(a, p[:, 1], 0.150, 0.034, 0.062, "cross") | (np.abs(p[:, 1] - 0.122) < 0.0028)))
        return mix(out, col("8a5a1e"), 0.55 * (np.abs(p[:, 1] - 0.100) < 0.0028))
    who.add(skirt.mesh([0.050, 0.10, 0.20, 0.34, 0.50, 0.66, 0.80, 0.90, 0.95, 0.985], 48, top=False, tuck=0.012), cloth, who.hem, name="skirt", drop=lambda m, w: 0.26 < m[1] < 0.92 and m[2] > 0 and abs(math.atan2(m[0], m[2])) < 0.50)
    # apron: bib, waist, a long front with flowers along the bottom
    cream = col("eee0c0")
    flat = Loft(skirt.rows, fold=lambda a, y: 1.024 + 0.030 * np.sin(a * 5 + 0.4) * step(0.9, 0.35, y) + 0.022 * step(0.95, 0.3, y))

    def apron(p, n):
        out = weave(p, cream, 0.022)
        s = p[:, 0]
        r = np.arctan2(p[:, 0], p[:, 2]) * 0.30
        flower = row_of(r, p[:, 1], 0.262, 0.074, 0.070)
        out = mix(out, col("b5562f"), 0.88 * flower)
        out = mix(out, col("4f7a4a"), 0.8 * row_of(r + 0.035, p[:, 1], 0.262, 0.034, 0.070, "cross"))
        for y in (0.218, 0.306):
            out = mix(out, col("b5562f"), 0.8 * (np.abs(p[:, 1] - y) < 0.0030))
        return mix(out, cream * v3(0.80, 0.72, 0.58), 0.5 * step(0.23, 0.17, p[:, 1]))
    side = lambda t: 0.74 - 0.10 * t
    who.add(flat.panel(lambda t: -side(t), side, lambda u: 0.185 + 0.012 * (2 * u - 1) ** 2, 0.975, 0.002, 0.007, 13, 9), apron, who.hem, angle=60, name="apron", drop=lambda m, w: w[0] * m[0] + w[2] * m[2] < -0.05 and m[1] > 0.24 and abs(math.atan2(m[0], m[2])) < 0.58)
    who.add(body.panel(lambda t: -0.60 + 0.03 * t, lambda t: 0.60 - 0.03 * t, 0.985, 1.215, 0.003, 0.007, 9, 6), lambda p, n: mix(weave(p, cream, 0.022), col("b5562f"), 0.8 * ((np.abs(p[:, 1] - 1.198) < 0.0028) | row_of(p[:, 0], p[:, 1], 1.178, 0.022, 0.026, "cross"))), who.trunk, angle=60, name="bib")
    for x in (-1, 1):
        who.add(body.strap([[x * 0.50, 1.205], [x * 0.60, 1.26], [x * 0.95, 1.315], [x * 1.57, 1.333], [x * 2.2, 1.315], [x * 2.6, 1.22], [x * 2.85, 1.10], [x * 2.95, 1.0]], 0.026, 0.006, 0.002, 16), lambda p, n: worn(p, LEATHER), who.trunk, angle=45, name="strap")
    who.add(body.belt(0.985, 0.036, 0.011, 0.008), lambda p, n: worn(p, LEATHER), who.trunk, angle=40, name="belt")
    buckle(who, body, 0.0, 0.985, 0.042, 0.044, who.trunk, 0.021)
    # a bow behind
    for x in (-1, 1):
        q = body.at(math.pi, 0.99, 0.022)
        who.add(clay(join(0.01, ell(q + v3(x * 0.034, 0.008, -0.006), v3(0.036, 0.021, 0.013), turned(z=x * 14)), lock([q + v3(x * 0.008, 0, 0), q + v3(x * 0.030, -0.075, -0.012), q + v3(x * 0.040, -0.150, -0.030)], [0.008, 0.013, 0.015], 0.4, [[0, 0, 1.0]] * 3)), q - v3(0.09, 0.19, 0.07), q + v3(0.09, 0.05, 0.05), 0.0068, 170), lambda p, n: weave(p, cream, 0.022), who.dress, name="bow")
    collar(who, col("f3ead6"), gap=0.16, r=0.062, y=1.342, tall=0.040, flare=0.030)
    puff = lambda a, y: 1 + 0.050 * np.sin(a * 6 + 1) * step(1.10, 1.05, np.abs(y - 1.18) + 0.95) + 0.03 * np.sin(y * 90)
    who.sleeve([[1.350, 0.010, 0.012, -0.045], [1.338, 0.040, 0.044, -0.034], [1.305, 0.064, 0.070, -0.012], [1.23, 0.071, 0.078, 0.006], [1.14, 0.074, 0.080, 0.018], [1.075, 0.066, 0.070, 0.025], [1.045, 0.050, 0.053, 0.028]], blue, puff, 18, ys=[1.045, 1.06, 1.085, 1.12, 1.16, 1.21, 1.26, 1.30, 1.325, 1.34, 1.35], paint=lambda p, n: weave(p, blue, 0.08))
    cuff = Loft([[1.022, 0.052, 0.055, who.sx + 0.030], [1.052, 0.055, 0.058, who.sx + 0.028]])
    who.add(cuff.mesh([1.022, 1.028, 1.046, 1.052], 16), lambda p, n: weave(p, deep, 0.05), who.arm, twin=True, name="cuff")
    who.sleeve([[0.79, 0.027, 0.031, 0.040, 0.010], [0.90, 0.036, 0.038, 0.036, 0.004], [1.03, 0.042, 0.044, 0.030]], who.skin, None, 12, ys=[0.79, 0.85, 0.94, 1.03], paint=lambda p, n: mix(weave(p, col("f0e2c6"), 0.05), who.lid_colours[0], step(0.875, 0.870, p[:, 1])), name="forearm")
    band_ = Loft([[0.835, 0.036, 0.040, who.sx + 0.039, 0.008], [0.857, 0.037, 0.041, who.sx + 0.038, 0.007]])
    who.add(band_.mesh([0.835, 0.840, 0.852, 0.857], 14), col("a8432c"), who.arm, twin=True, name="bangle")
    faces.soft_hand(who, 0.94, wood=face == "c")
    who.boots("4a2f22", 0.92, tall=0.20, cuff=0, shaft=0.052, tris=360)
    basket(who)
    return who


def basket(who):
    """Hangs from her left hand: woven, with apples and a cloth."""
    at = v3(who.sx + 0.052, 0.470, 0.030)
    straw, dark = col("c08a4a"), col("7d5229")
    ribs = 14
    weft = lambda a, y: 1 + 0.030 * np.sign(np.sin(a * ribs)) * np.where(np.floor((y - 0.004) / 0.0195) % 2 < 1, 1, -1) * step(0.004, 0.012, y)
    side = Loft([[0.0, 0.088, 0.108], [0.07, 0.104, 0.130], [0.150, 0.118, 0.148]], fold=weft)
    ys = [0.0] + [v for i in range(7) for v in (0.006 + i * 0.0195, 0.0195 * (i + 1))] + [0.146]
    v, f = side.mesh(ys, 28, top=False)
    inner = Loft([[0.05, 0.090, 0.112], [0.150, 0.108, 0.138]])
    v2, f2 = inner.mesh([0.10, 0.150], 20, top=False)
    lathe = lambda p, n: None

    def woven(p, n):
        q = p - at
        a = np.arctan2(q[:, 0] / 0.8, q[:, 2])
        row = np.floor((q[:, 1] - 0.004) / 0.0195)
        over = np.sin(a * ribs) * np.where(row % 2 < 1, 1, -1)
        out = mix(tiled(dark, p), np.clip(straw * 1.15, 0, 1), step(-0.5, 0.5, over))
        thread = np.abs(np.modf(np.abs((q[:, 1] - 0.004) / 0.0195))[0] - 0.5) * 2
        out = out * (1 - 0.40 * step(0.72, 1.0, thread))[:, None]
        return out * (0.9 + 0.25 * noise(p * v3(60, 200, 60)))[:, None]
    hold = who.one("HandL")
    who.add((v + at, f), woven, hold, angle=60, fine=1.15, name="basket")
    who.add((v2 + at, [q[::-1] for q in f2]), dark * 0.8, hold, name="basket_in")
    a = np.linspace(0, TAU, 25)
    rim = np.stack([np.sin(a) * 0.114, 0.150 + 0 * a, np.cos(a) * 0.144], 1) + at
    twist = lambda p, n: mix(tiled(dark, p), straw * 1.15, step(-0.3, 0.3, np.sin(np.arctan2(p[:, 0] - at[0], p[:, 2] - at[2]) * 34 + p[:, 1] * 300)))
    who.add(sweep(rim, 0.0125, 0.0125, 7, out=(0, 1, 0)), twist, hold, name="rim")
    u = np.linspace(-1, 1, 13)
    hoop = np.stack([0 * u, 0.145 + 0.180 * np.sqrt(np.clip(1 - np.abs(u) ** 2.6, 0, 1)), u * 0.136], 1) + at
    who.add(sweep(hoop, 0.0115, 0.0085, 7, out=(1, 0, 0)), lambda p, n: mix(tiled(dark, p), straw * 1.1, step(-0.3, 0.3, np.sin(p[:, 1] * 420 + p[:, 2] * 420))), hold, name="handle")
    who.add(clay(join(0.02, ell(at + v3(0, 0.120, 0), v3(0.100, 0.030, 0.128)), ell(at + v3(0.085, 0.140, 0.075), v3(0.040, 0.016, 0.050), turned(z=-25)), ell(at + v3(0.108, 0.115, 0.085), v3(0.012, 0.034, 0.036))), at + v3(-0.13, 0.07, -0.16), at + v3(0.15, 0.19, 0.17), 0.010, 260), lambda p, n: mix(weave(p, col("f0e4cc"), 0.04), col("b5562f"), 0.7 * (np.modf(np.abs(p[:, 2] / 0.030))[0] < 0.16)), hold, name="linen")
    for i, (x, y, z, r) in enumerate(((-0.030, 0.160, 0.050, 0.043), (0.034, 0.158, 0.008, 0.042), (-0.028, 0.158, -0.052, 0.042), (0.020, 0.150, 0.078, 0.036), (0.030, 0.152, -0.080, 0.036))):
        c = at + v3(x, y, z)
        red = col("c8392b") if i != 3 else col("d98f2e")
        apple = cut(0.014, ell(c, v3(r, r * 0.92, r)), ell(c + v3(0, r * 1.08, 0), v3(r, r, r) * 0.34))
        who.add(clay(apple, c - r * 1.3, c + r * 1.3, 0.0085, 90), lambda p, n, c=c, red=red, r=r: mix(tiled(red, p), col("e8b24a"), 0.55 * step(0.45, 1.0, (p[:, 1] - c[1]) / r) * step(0.4, 0.7, noise(p * 60))), hold, name="apple")


# ---------- the blacksmith: a door with a beard ----------

def blacksmith():
    who = Body("blacksmith", "c98557", big=1.12, down=0.032, shoulder=0.252, head=(0.146, 0.158, 0.148), eye=(0.055, 1.624, 0.032))
    shirt, hide, hair = col("dcc18c"), col("5b3d2c"), "221b1b"
    who.face(jaw=(0.126, 0.106, 0.114), cheek=0.052, chin=0.046, nose=(0.030, 0.034, 0.004), brow=0.014)
    who.eyes("3a2314")
    who.brows(hair, thick=0.0135, wide=0.038, inner=-0.006, bush=1.15)
    who.speak()
    who.neck(0.080)
    full_beard(who, hair, low=1.345, wide=1.10, out=1.10, n=15, tris=1300, tash=0.021, pointed=0.35)
    at, c = who.on_head, who.c
    fs = [cap(who, 1.045, 1.715)]
    for i, (az, el) in enumerate(((-0.75, 0.86), (-0.42, 1.0), (-0.08, 1.05), (0.28, 1.0), (0.62, 0.9), (0.95, 0.72))):       # thrown back off the brow in waves
        fs.append(lock(curve([at(az, el - 0.20, 1.04), at(az * 1.1, el + 0.10, 1.13), at(az * 1.5, 1.32, 1.12), at(math.copysign(2.4, az), 0.95, 1.13), at(math.copysign(2.7, az), 0.35, 1.13)], 9), [0.014, 0.036, 0.040, 0.036, 0.022], 0.7, c))
    for x in (-1, 1):
        for az, top, low in ((1.45, 0.55, -0.42), (1.85, 0.6, -0.66), (2.3, 0.5, -0.80), (2.8, 0.45, -0.85)):
            fs.append(lock(curve([at(x * az, top, 1.08), at(x * (az + 0.10), 0.05, 1.14), at(x * az, low * 0.6, 1.10), at(x * (az - 0.16), low, 1.17)], 8), [0.030, 0.038, 0.032, 0.010], 0.7, c))
    who.hair(hair, fs, (-0.21, 1.42, -0.22), (0.21, 1.86, 0.20), 1400, k=0.004)
    body = Loft([[0.90, 0.192, 0.158, 0, 0.004], [1.00, 0.196, 0.164, 0, 0.012], [1.10, 0.218, 0.176, 0, 0.012], [1.20, 0.240, 0.176, 0, 0.004], [1.285, 0.236, 0.156, 0, -0.004], [1.345, 0.178, 0.124, 0, -0.006], [1.385, 0.104, 0.096], [1.41, 0.084, 0.084]], 2.35)
    who.add(body.mesh([0.93, 1.0, 1.06, 1.12, 1.18, 1.24, 1.29, 1.33, 1.36, 1.39, 1.41], 28), lambda p, n: weave(p, shirt, 0.09), who.trunk, name="shirt")
    ring = Loft([[1.352, 0.104, 0.104, 0, 0.004], [1.40, 0.090, 0.090, 0, 0.004]])
    who.add(ring.belt(1.392, 0.026, 0.012, sides=20), lambda p, n: weave(p, shirt * 0.9, 0.05), who.one("Chest"), name="neckband")
    under = Loft([[0.66, 0.226, 0.196, 0, 0.004], [0.80, 0.214, 0.182, 0, 0.004], [0.99, 0.194, 0.162, 0, 0.010]], 2.35, fold=lambda a, y: 1 + 0.03 * np.sin(a * 8) * step(0.95, 0.66, y))
    who.add(under.mesh([0.66, 0.74, 0.84, 0.94, 0.985], 32, top=False, tuck=0.010), lambda p, n: weave(p, shirt * 0.86, 0.09), who.hem, name="tail")

    def leather(p, n):
        out = worn(p, hide, 0.35)
        return mix(out, hide * 0.55, 0.4 * step(0.80, 0.60, p[:, 1]))
    thread = col("b98a52")
    low, side = 0.590, 1.32
    big = Loft([[0.55, 0.252, 0.226, 0, 0.006], [0.70, 0.238, 0.206, 0, 0.008], [0.86, 0.218, 0.182, 0, 0.010], [0.99, 0.200, 0.166, 0, 0.012]], 2.35, fold=lambda a, y: 1 + 0.030 * np.sin(a * 5 + 0.7) * step(0.95, 0.60, y))

    def skirt_paint(p, n):
        out = leather(p, n)
        a = np.abs(np.arctan2(p[:, 0] / 0.24, p[:, 2] / 0.205))
        run = a * 0.22
        seam = stitches(p[:, 1] - (low + 0.026), run) * (a < side - 0.09) + stitches((a - side + 0.10) * 0.22, p[:, 1]) * (p[:, 1] > low + 0.026)
        return mix(out, thread, np.clip(seam, 0, 1) * 0.9)
    who.add(big.panel(-side, side, lambda u: low + 0.020 * (2 * u - 1) ** 4, 0.985, 0.004, 0.011, 17, 6), skirt_paint, who.hem, angle=50, name="apron")
    half = lambda t: 0.92 - 0.30 * step(0.15, 1.0, t)

    def bib_paint(p, n):
        out = leather(p, n)
        edge = 0.142 - 0.030 * step(1.03, 1.28, p[:, 1])
        seam = stitches(p[:, 1] - 1.262, p[:, 0]) * (np.abs(p[:, 0]) < edge) + stitches(np.abs(p[:, 0]) - edge, p[:, 1]) * (p[:, 1] < 1.262)
        return mix(out, thread, np.clip(seam, 0, 1) * 0.9)
    who.add(body.panel(lambda t: -half(t), half, 0.985, 1.280, 0.005, 0.011, 9, 7), bib_paint, who.trunk, angle=50, name="bib")
    for x in (-1, 1):
        who.add(body.strap([[x * 0.55, 1.262], [x * 0.66, 1.315], [x * 1.0, 1.352], [x * 1.57, 1.366], [x * 2.2, 1.350], [x * 2.75, 1.27], [x * 3.4, 1.12], [x * 3.75, 1.0]], 0.038, 0.009, 0.004, 18), lambda p, n: worn(p, hide * 1.2, 0.4), who.trunk, angle=45, name="strap")
        q = body.at(x * 0.555, 1.262, 0.026)
        who.add(clay(ell(q, v3(0.012, 0.012, 0.008)), q - 0.02, q + 0.02, 0.005, 50), IRON, who.trunk, ao=0.5, name="stud")
    belt = Loft(body.rows, 2.35)
    who.add(belt.belt(0.990, 0.046, 0.013, 0.014), lambda p, n: worn(p, LEATHER * 0.95), who.trunk, angle=40, name="belt")
    buckle(who, body, 0.0, 0.990, 0.058, 0.056, who.trunk, 0.030, col("a99a78"))
    # his hammer, through a loop on the right hip
    h = v3(-0.182, 0.0, 0.158)
    lean = turned(z=-9, y=-34)
    put = lambda g: (g[0] @ lean.T + h + v3(0, 0.900, 0), g[1])
    who.add(put(sweep([[0, 0.115, 0], [0, 0.0, 0], [0, -0.100, 0]], [0.012, 0.0135, 0.015], sides=8, out=(0, 0, 1))), lambda p, n: worn(p, col("a4743f"), 0.3), who.one("Hips"), name="haft")
    who.add(put(block((0.136, 0.078, 0.074), (0, -0.126, 0), bevel=0.014)), lambda p, n: mix(tiled(IRON * 0.72, p), IRON * 0.95, step(0.5, 0.8, noise(p * 60))), who.one("Hips"), angle=30, name="hammer")
    who.add(put(block((0.036, 0.040, 0.044), (0, 0.030, 0), bevel=0.006)), lambda p, n: worn(p, LEATHER * 0.8), who.one("Hips"), angle=40, name="loop")
    # arms like gateposts
    crease = lambda a, y: 1 + 0.040 * np.sin(y * 95 + 2 * np.sin(a)) * step(1.24, 1.12, y)
    who.sleeve([[1.385, 0.014, 0.014, -0.070], [1.366, 0.060, 0.066, -0.050], [1.320, 0.094, 0.098, -0.020], [1.22, 0.099, 0.104, 0.008], [1.13, 0.097, 0.100, 0.020], [1.07, 0.082, 0.084, 0.028]], shirt, crease, 18, ys=[1.07, 1.09, 1.12, 1.15, 1.19, 1.235, 1.28, 1.325, 1.355, 1.374, 1.385], paint=lambda p, n: weave(p, shirt, 0.09))
    roll = Loft([[1.040, 0.082, 0.085, who.sx + 0.030], [1.066, 0.098, 0.101, who.sx + 0.028], [1.095, 0.099, 0.102, who.sx + 0.025], [1.118, 0.088, 0.091, who.sx + 0.022]])
    who.add(roll.mesh([1.040, 1.051, 1.080, 1.107, 1.118], 18), lambda p, n: mix(weave(p, shirt * 1.04, 0.06), shirt * 0.62, 0.7 * bell(p[:, 1] - 1.079, 0.004)), who.arm, twin=True, name="roll")
    who.sleeve([[0.80, 0.045, 0.048, 0.041, 0.010], [0.90, 0.060, 0.062, 0.037, 0.004], [0.98, 0.069, 0.070, 0.033], [1.06, 0.064, 0.066, 0.029]], who.skin, None, 14, ys=[0.80, 0.87, 0.94, 1.0, 1.06], name="forearm")
    glove = Loft([[0.795, 0.050, 0.054, who.sx + 0.040, 0.010], [0.86, 0.062, 0.065, who.sx + 0.038, 0.006], [0.925, 0.078, 0.081, who.sx + 0.036, 0.003]])
    dark = col("4b3022")
    who.add(glove.mesh([0.795, 0.83, 0.87, 0.905, 0.918, 0.925], 16), lambda p, n: mix(worn(p, dark, 0.4), dark * 0.45, 0.8 * (np.abs(p[:, 1] - 0.898) < 0.003)), who.arm, twin=True, angle=50, name="gauntlet")
    who.hand(dark, size=1.30, glove=True)
    who.trousers("2f2a2b", 0.092)
    who.boots("704428", 1.22, tall=0.380, shaft=0.085, cuff=0.052)
    return who


# ---------- the good wizard: a tall hat and a great deal of beard ----------

def good_wizard():
    who = Body("good_wizard", "efbd98", big=1.14, down=0.036, shoulder=0.200, head=(0.144, 0.160, 0.146), blush=0.44)
    who.short = False
    blue, night, gold, white = col("3f5fae"), col("2a3f7c"), col("e2ac3b"), "efe9dc"
    who.face(jaw=(0.108, 0.100, 0.108), cheek=0.058, nose=(0.031, 0.044, 0.006), brow=0.012)
    who.eyes("3f6f9a", big=0.60, droop=0.34)
    who.brows(white, thick=0.0125, wide=0.040, lift=0.004, outer=-0.014, bush=1.3)
    who.speak()
    who.neck(0.056)
    at, c = who.on_head, who.c
    # hair falling to the shoulders each side, and the beard down his front
    fs = [cap(who, 1.06, 1.705)]
    for x in (-1, 1):
        for az, r, low, z in ((3.14, 0.036, 1.285, -0.130), (1.22, 0.026, 1.335, 0.030), (1.55, 0.034, 1.300, -0.010), (1.95, 0.036, 1.285, -0.060), (2.4, 0.036, 1.280, -0.105), (2.9, 0.036, 1.285, -0.125)):
            s = math.sin(az)
            fs.append(lock(curve([at(x * az, 0.30, 1.05), at(x * az, -0.20, 1.14), [x * (0.040 + 0.145 * s), 1.46, z * 1.10], [x * (0.050 + 0.150 * s), low + 0.03, z * 1.25], [x * (0.030 + 0.150 * s), low - 0.018, z * 1.32 + 0.004]], 11), [r * 0.8, r, r * 1.10, r * 0.9, 0.006], 0.62, v3(0, 1.46, -0.01)))
    who.hair(white, fs, (-0.24, 1.23, -0.22), (0.24, 1.84, 0.18), 1300, hold=lambda p: {"Head": float(step(1.30, 1.46, p[1])), "Chest": 1 - float(step(1.30, 1.46, p[1]))})
    rng = np.random.default_rng(5)
    fs = [ell(v3(0, 1.485, 0.050), v3(0.106, 0.070, 0.092)), lock(curve([[0, 1.47, 0.085], [0, 1.33, 0.150], [0.004, 1.20, 0.172], [0.010, 1.08, 0.172]], 9), [0.074, 0.078, 0.052, 0.012], 0.50, v3(0, 1.3, -0.4))]
    for i in range(13):
        a = (i / 12 * 2 - 1)
        top = v3(math.sin(a * 1.5) * 0.112, 1.560 - 0.045 * math.cos(a * 1.5), 0.030 + math.cos(a * 1.5) * 0.112)
        end = v3(a * 0.050 + 0.010, 1.115 + 0.150 * abs(a) ** 1.3 + rng.uniform(-0.012, 0.012), 0.186 - 0.020 * abs(a))
        fs.append(lock(curve([top, [math.sin(a * 1.5) * 0.120, 1.455, 0.045 + math.cos(a * 1.5) * 0.105], [a * 0.108, 1.31, 0.178 - 0.045 * a * a], end], 10), [0.016, 0.026, 0.026, 0.005], 0.62, v3(0, 1.40, -0.1)))
    f = cut(0.008, join(0.0065, *fs), ell(v3(0, who.mouth[1] - 0.002, 0.17), v3(0.020, 0.007, 0.06)))
    for x in (-1, 1):
        f = join(0.004, f, lock(curve([[x * 0.004, 1.556, who.mouth_z + 0.014], [x * 0.038, 1.553, who.mouth_z + 0.014], [x * 0.080, 1.515, who.mouth_z - 0.006], [x * 0.098, 1.455, who.mouth_z - 0.010]], 9), [0.015, 0.021, 0.017, 0.004], 0.8, c))
    who.add(clay(f, v3(-0.17, 1.05, -0.07), v3(0.17, 1.63, 0.25), 0.0072, 1250), who.strands(white, tone=0.22), beard_hold(1.50, 1.36), fine=1.0, angle=70, name="beard")
    # the hat: a wide brim that has been rained on, a cone that gave up near the top
    a = np.arange(36) * TAU / 36
    tip, base = turned(x=-7), v3(0, 1.712, -0.006)
    rs = [0.125, 0.165, 0.215, 0.265, 0.312, 0.322]
    wave = lambda r: (0.022 * np.sin(a * 2 + 2.2) + 0.010 * np.sin(a * 3 + 1)) * (r / 0.32) ** 2 - 0.20 * np.maximum(r - 0.15, 0) * (1 + 0.3 * np.cos(a * 2))
    up = [np.stack([np.sin(a) * r * 1.02, wave(r) + 0.007, np.cos(a) * r], 1) for r in rs]
    dn = [np.stack([np.sin(a) * r * 1.02, wave(r) - 0.008, np.cos(a) * r], 1) for r in rs[::-1]]
    dn[0][:, 1] += 0.005
    v = np.vstack(up + dn)

    def felt(p, n):
        q = (p - base) @ tip
        out = weave(p, blue, 0.05)
        r = np.hypot(q[:, 0], q[:, 2])
        out = mix(out, night, 0.5 * (n[:, 1] < -0.2))
        return mix(out, gold, 0.9 * ((r > 0.302) & (q[:, 1] < 0.02)))
    who.add((v @ tip.T + base, fix(v, grid_faces(12, 36))), felt, who.one("Head"), angle=60, name="brim")
    spine = curve([[0, 0.0, 0], [0.002, 0.09, -0.004], [0.004, 0.19, -0.014], [-0.004, 0.275, -0.030], [-0.040, 0.335, -0.048], [-0.092, 0.345, -0.056], [-0.128, 0.312, -0.054]], 15)
    v, f = sweep(spine, [0.158, 0.148, 0.134, 0.118, 0.104, 0.090, 0.077, 0.066, 0.056, 0.047, 0.040, 0.033, 0.026, 0.017, 0.005], sides=20, out=(0, 0, 1))
    k = np.arctan2(v[:, 0], v[:, 2])
    v = v + unit(v - np.repeat(spine, 20, 0)) * (0.006 * np.sin(v[:, 1] * 62 + 1.5 * np.sin(k + 1)) * step(0.05, 0.20, v[:, 1]))[:, None]
    stars = [(0.7, 0.155, 0.020), (-0.75, 0.120, 0.016), (-0.25, 0.225, 0.015), (2.2, 0.14, 0.020), (3.4, 0.19, 0.016), (4.3, 0.11, 0.017)]

    def cone(p, n):
        q = (p - base) @ tip
        out = weave(p, blue, 0.05)
        out = mix(out, night, 0.35 * step(0.22, 0.34, q[:, 1]))
        a_ = np.arctan2(q[:, 0], q[:, 2])
        r = np.hypot(q[:, 0], q[:, 2])
        for sa, sy, sr in stars:
            d = np.angle(np.exp(1j * (a_ - sa)))
            out = mix(out, gold, 0.75 * motif(d * r / sr, (q[:, 1] - sy) / sr, "star"))
        return out
    hat_hold = lambda p: {"Head": 1 - float(step(1.80, 1.98, p[1])), "Hat": float(step(1.80, 1.98, p[1]))}
    who.add((v @ tip.T + base, f), cone, hat_hold, angle=70, name="cone")
    ring = Loft([[0.0, 0.156, 0.156], [0.06, 0.146, 0.146]])
    v, f = ring.belt(0.030, 0.036, 0.008, 0.004, 24)
    who.add((v @ tip.T + base, f), lambda p, n: mix(tiled(gold, p), gold * 0.6, 0.6 * (np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 14)) < 0.18)), who.one("Head"), angle=40, name="hatband")
    s = np.arange(10) * TAU / 10
    r = np.where(np.arange(10) % 2 == 0, 0.034, 0.0155)
    star = np.vstack([np.stack([np.sin(s) * r, np.cos(s) * r, 0 * s], 1), [[0, 0, 0.012], [0, 0, -0.006]]])
    sf = [[i, 10, (i + 1) % 10] for i in range(10)] + [[(i + 1) % 10, 11, i] for i in range(10)]
    who.add((star @ turned(x=-14).T @ tip.T + base + tip @ v3(0, 0.036, 0.172), fix(star, sf)), np.clip(gold * 1.12 + 0.04, 0, 1), who.one("Head"), angle=20, ao=0.5, name="star")
    # robe
    body = Loft([[0.90, 0.166, 0.146, 0, 0.004], [1.00, 0.160, 0.142, 0, 0.008], [1.12, 0.176, 0.148, 0, 0.006], [1.24, 0.184, 0.138], [1.32, 0.150, 0.108], [1.375, 0.080, 0.080]])
    sway = lambda a, y: 1 + (0.050 * np.sin(a * 7 + 1.2) + 0.022 * np.sin(a * 12)) * step(0.95, 0.25, y)
    robe = Loft([[0.035, 0.322, 0.300, 0, 0.004], [0.12, 0.306, 0.284, 0, 0.004], [0.40, 0.258, 0.238, 0, 0.004], [0.70, 0.206, 0.188, 0, 0.004], [0.93, 0.168, 0.150, 0, 0.006], [1.0, 0.162, 0.144, 0, 0.008]], fold=sway)
    placket = lambda p: np.abs(np.arctan2(p[:, 0], p[:, 2])) * (0.16 + 0.17 * step(1.0, 0.0, p[:, 1]))

    def robes(p, n):
        out = mix(weave(p, blue, 0.07), night, 0.45 * step(0.75, 0.05, p[:, 1]))
        u = np.arctan2(p[:, 0], p[:, 2]) * 0.31
        out = mix(out, gold, 0.75 * (row_of(u, p[:, 1], 0.175, 0.046, 0.088, "star") | (np.abs(p[:, 1] - 0.137) < 0.0028)))
        out = mix(out, weave(p, gold, 0.06), (p[:, 1] < 0.115).astype(float))
        out = mix(out, gold * 0.55, 0.6 * (np.abs(p[:, 1] - 0.104) < 0.0026))
        d = placket(p)
        front = p[:, 2] > 0
        out = mix(out, weave(p, gold, 0.06), ((np.abs(d - 0.026) < 0.0125) & front).astype(float))
        return mix(out, night * 0.42, 0.85 * (bell(d, 0.0055) * front))
    who.add(body.mesh([0.94, 1.0, 1.06, 1.12, 1.18, 1.24, 1.29, 1.33, 1.375], 26), lambda p, n: weave(p, blue, 0.07), who.trunk, name="bodice")
    who.add(robe.mesh([0.035, 0.09, 0.20, 0.36, 0.52, 0.68, 0.82, 0.93, 0.995], 46, top=False, tuck=0.013), robes, who.hem, name="robe")
    # the short cape over his shoulders
    shawl = Loft([[1.125, 0.318, 0.226, 0, -0.006], [1.20, 0.304, 0.212, 0, -0.006], [1.28, 0.250, 0.172, 0, -0.006], [1.335, 0.180, 0.130, 0, -0.004], [1.385, 0.096, 0.092, 0, 0.0], [1.41, 0.078, 0.080]], 2.15, fold=lambda a, y: 1 + 0.030 * np.sin(a * 6 + 0.6) * step(1.30, 1.13, y))

    def cape(p, n):
        out = mix(weave(p, night * 1.18, 0.07), night, 0.3 * step(1.25, 1.13, p[:, 1]))
        d = p[:, 1] - shawl_edge(p)
        return mix(out, gold, 0.92 * ((np.abs(d - 0.024) < 0.0075) | (np.abs(d - 0.042) < 0.002)))
    shawl_edge = lambda p: 1.128 + 0.050 * np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]))) ** 2
    who.add(shawl.panel(0.06, TAU - 0.06, lambda u: 1.128 + 0.050 * np.sin(0.06 + u * (TAU - 0.12)) ** 2, 1.41, 0.0, 0.009, 31, 6), cape, lambda p: {"Chest": 1.0} if abs(p[0]) < 0.14 else {"Chest": 0.55, "Arm" + ("L" if p[0] > 0 else "R"): 0.45}, angle=60, name="cape")
    who.add(body.belt(0.985, 0.050, 0.014, 0.004), lambda p, n: worn(p, LEATHER * 0.8), who.trunk, angle=40, name="belt")
    buckle(who, body, 0.10, 0.985, 0.064, 0.066, who.trunk, 0.020)
    # sleeves wide enough to lose things in
    flow = lambda a, y: 1 + 0.040 * np.sin(a * 5 + 1) * step(1.10, 0.85, y)
    sl = [[0.775, 0.112, 0.146, 0.052, -0.022], [0.84, 0.104, 0.132, 0.048, -0.016], [0.96, 0.086, 0.102, 0.038, -0.006], [1.10, 0.073, 0.080, 0.022], [1.22, 0.076, 0.082, 0.006], [1.310, 0.072, 0.078, -0.018], [1.345, 0.046, 0.050, -0.040], [1.36, 0.012, 0.012, -0.055]]

    def cuffs(p, n):
        out = weave(p, blue, 0.07)
        d = p[:, 1] - 0.775
        u = np.arctan2(p[:, 0] - who.sx - 0.045, p[:, 2]) * 0.105
        out = mix(out, weave(p, gold, 0.06), (d < 0.048).astype(float))
        out = mix(out, gold * 0.55, 0.6 * (np.abs(d - 0.040) < 0.0025))
        return mix(out, gold, 0.75 * (row_of(u, d, 0.082, 0.036, 0.055, "star") | (np.abs(d - 0.060) < 0.0024)))
    who.sleeve(sl, blue, flow, 20, ys=[0.775, 0.80, 0.84, 0.90, 0.97, 1.04, 1.12, 1.21, 1.30, 1.335, 1.355], tuck=0.012, paint=cuffs)
    lining = Loft([[0.785, 0.098, 0.130, who.sx + 0.052, -0.022], [0.90, 0.066, 0.086, who.sx + 0.040, -0.008]])
    v, f = lining.mesh([0.785, 0.90], 16, bottom=False)
    who.add((v, [q[::-1] for q in f]), night * 0.55, who.arm, twin=True, name="lining")
    who.sleeve([[0.79, 0.032, 0.036, 0.040, 0.010], [0.90, 0.040, 0.043, 0.036, 0.004]], who.skin, None, 10, ys=[0.79, 0.90], name="wrist")
    who.hand(size=1.10)
    # a bottle of something bright on his belt
    q = v3(-0.118, 0.0, 0.176)
    who.add(clay(join(0.012, rbox(q + v3(0, 0.835, 0), v3(0.024, 0.036, 0.018), 0.012), lock([q + v3(0, 0.86, 0), q + v3(0, 0.893, 0)], [0.012, 0.010])), q + v3(-0.04, 0.78, -0.04), q + v3(0.04, 0.92, 0.04), 0.006, 200), lambda p, n: mix(tiled(col("9fd06a"), p), col("e9f7b0"), step(0.79, 0.86, p[:, 1]) * 0.6), who.one("Hips"), ao=0.4, name="bottle")
    who.add(block((0.030, 0.022, 0.030), q + v3(0, 0.902, 0), bevel=0.005), col("b78a56"), who.one("Hips"), name="cork")
    who.add(sweep([q + v3(0, 0.89, 0.006), q + v3(0.002, 0.94, 0.0), q + v3(0.004, 0.985, -0.020)], 0.006, sides=6), LEATHER * 0.8, who.one("Hips"), name="cord")
    who.boots("4a3226", 1.02, tall=0.20, cuff=0, shaft=0.058, tris=320)
    return who


# ---------- the evil wizard: all points ----------

def evil_wizard():
    who = Body("evil_wizard", "9aa37c", big=1.08, down=0.020, shoulder=0.182, head=(0.132, 0.164, 0.140), eye=(0.052, 1.630, 0.030), mouth_y=1.520, blush=0.0)
    who.short = False
    who.blush = mix(who.skin, col("55604e"), 0.45)
    plum, ink, red, hood = col("4a3268"), col("241a30"), col("b3202c"), col("2b2436")
    who.face(jaw=(0.086, 0.110, 0.098), jaw_at=(1.525, 0.022), cheek=0.036, chin=0.026, chin_out=0.012, nose=(0.024, 0.052, 0.018), nose_kind="hawk", brow=0.017, gaunt=0.026, tris=1500, ears=0,
             paint=lambda p, n, c: mix(mix(c, who.skin * 0.55, 0.65 * np.clip(sum(bell(np.linalg.norm((p - v3(x * 0.066, 1.545, 0.095)) * v3(1.2, 0.7, 0.8), axis=-1), 0.030) for x in (-1, 1)), 0, 1)),
                                       col("4d3a4a"), 0.60 * np.clip(sum(bell(np.linalg.norm((p - v3(x * 0.052, 1.612, 0.13)) * v3(1, 1, 0.6), axis=-1), 0.026) for x in (-1, 1)), 0, 1)))
    who.eyes("e0321f", white="e8d9a8", big=0.50, droop=0.16, lash=1.0)
    who.brows("17121a", thick=0.0125, wide=0.040, inner=-0.020, outer=0.020, lift=-0.004)
    who.speak()
    who.neck(0.050)
    z = who.mouth_z
    fs = []
    for x in (-1, 1):
        fs.append(lock(curve([[x * 0.004, 1.543, z + 0.007], [x * 0.036, 1.538, z + 0.002], [x * 0.054, 1.505, z - 0.018], [x * 0.052, 1.445, z - 0.016]], 9), [0.007, 0.0095, 0.008, 0.002], 0.8, who.c))
    who.hair("17121a", fs, (-0.09, 1.42, 0.05), (0.09, 1.57, 0.20), 260, h=0.0045, name="tash")
    f = join(0.005, *[lock(curve([[x * 0.022, 1.478, 0.098], [x * 0.020, 1.425, 0.128], [x * 0.004, 1.300, 0.158]], 8), [0.014, 0.018, 0.003]) for x in (-1, 0, 1)])
    who.add(clay(f, v3(-0.06, 1.28, 0.05), v3(0.06, 1.51, 0.19), 0.0055, 280), who.strands("17121a"), beard_hold(1.47, 1.38), angle=70, name="goatee")
    # long black hair either side of the face, inside the hood
    fs = [lock(curve([[x * 0.105, 1.70, 0.095], [x * 0.126, 1.60, 0.088], [x * 0.128, 1.46, 0.092], [x * (0.110 - 0.02 * i), 1.30 - 0.04 * i, 0.135 + 0.01 * i]], 9), [0.018, 0.024, 0.022, 0.003], 0.7, v3(0, 1.5, 0)) for x in (-1, 1) for i in (0, 1)]
    who.hair("17121a", fs, (-0.18, 1.22, 0.02), (0.18, 1.74, 0.19), 420, hold=lambda p: {"Head": float(step(1.30, 1.48, p[1])), "Chest": 1 - float(step(1.30, 1.48, p[1]))}, name="locks")
    # hood: a peak over the brow, falling to the shoulders
    shell = join(0.03, ell(v3(0, 1.655, -0.020), v3(0.168, 0.182, 0.172)), lock([[0, 1.60, -0.035], [0, 1.42, -0.040]], [0.158, 0.140]), ell(v3(0, 1.795, 0.085), v3(0.060, 0.034, 0.080), turned(x=22)))
    open_ = join(0.02, ell(v3(0, 1.625, 0.085), v3(0.122, 0.150, 0.175)), ell(v3(0, 1.45, 0.12), v3(0.112, 0.16, 0.16)))
    inner = join(0.03, ell(v3(0, 1.645, -0.015), v3(0.148, 0.168, 0.152)), lock([[0, 1.60, -0.03], [0, 1.36, -0.03]], [0.142, 0.126]))
    h = cut(0.008, shell, open_, inner)
    who.add(clay(lambda p: np.maximum(h(p), 1.37 - p[:, 1]), v3(-0.20, 1.36, -0.22), v3(0.20, 1.87, 0.20), 0.0085, 1100), lambda p, n: mix(weave(p, hood, 0.06), red * 0.75, 0.0 * p[:, 1]), lambda p: {"Head": float(step(1.38, 1.48, p[1])), "Chest": 1 - float(step(1.38, 1.48, p[1]))}, angle=55, name="hood")
    # horns: thick at the root, ringed, the tips turned in
    for part in (0,):
        path = curve([[0.080, 1.765, 0.020], [0.150, 1.812, 0.018], [0.205, 1.895, 0.010], [0.212, 1.990, 0.004], [0.172, 2.070, 0.006], [0.118, 2.100, 0.014]], 17)
        v, f = sweep(path, [0.040, 0.039, 0.036, 0.031, 0.025, 0.017, 0.003], sides=9, out=(0, 0, 1))
        ringed = np.repeat(1 + 0.10 * (np.arange(17) % 2) * (np.arange(17) < 12), 9)[:, None]
        v = np.repeat(path, 9, 0) + (v - np.repeat(path, 9, 0)) * ringed
        who.add((v, f), lambda p, n: mix(tiled(col("2a2530"), p), col("8d7f86"), 0.75 * step(1.97, 2.10, p[:, 1]) + 0.16 * step(0.4, 0.8, noise(p * v3(20, 90, 20)))), who.one("Head"), twin=True, angle=50, name="horn")
    # a crown of thorns of iron with one red stone
    for i, a in enumerate(np.linspace(-1.0, 1.0, 5)):
        r = v3(math.sin(a) * 0.150, 1.778 + 0.012 * math.cos(a * 2), math.cos(a) * 0.150 - 0.010)
        tall = 0.095 if i == 2 else 0.066 if i in (1, 3) else 0.048
        who.add(sweep([r - v3(0, 0.02, 0), r + v3(math.sin(a) * 0.012, tall * 0.5, 0.004), r + v3(math.sin(a) * 0.030, tall, -0.012)], [0.014, 0.010, 0.001], [0.007, 0.006, 0.001], 4, out=(math.sin(a), 0, math.cos(a))), col("4b4753"), who.one("Head"), angle=20, name="thorn")
    a = np.linspace(-1.35, 1.35, 15)
    ring = np.stack([np.sin(a) * 0.158, 1.752 + 0.016 * np.cos(a * 2), np.cos(a) * 0.162 - 0.012], 1)
    who.add(band(ring, np.stack([np.sin(a), 0 * a, np.cos(a)], 1), 0.026, 0.008), col("4b4753"), who.one("Head"), angle=30, name="circlet")
    gem = v3(0, 1.770, 0.166)
    who.add(clay(ell(gem, v3(0.014, 0.019, 0.010)), gem - 0.03, gem + 0.03, 0.006, 60), mix(red, col("ff4a3a"), 0.6), who.one("Head"), ao=0, angle=20, name="gem")
    # robe, open over a darker one
    body = Loft([[0.90, 0.140, 0.120, 0, 0.004], [1.00, 0.128, 0.112, 0, 0.006], [1.12, 0.146, 0.124, 0, 0.004], [1.24, 0.168, 0.126], [1.31, 0.150, 0.106], [1.375, 0.074, 0.076]], 2.3)
    sway = lambda a, y: 1 + (0.050 * np.sin(a * 6 + 0.8) + 0.024 * np.sin(a * 11)) * step(0.95, 0.25, y)
    robe = Loft([[0.030, 0.292, 0.272, 0, 0.004], [0.12, 0.274, 0.254, 0, 0.004], [0.45, 0.218, 0.200, 0, 0.004], [0.75, 0.168, 0.150, 0, 0.004], [0.93, 0.138, 0.120, 0, 0.006], [1.0, 0.130, 0.114, 0, 0.006]], 2.3, fold=sway)

    def robes(p, n):
        out = mix(weave(p, plum, 0.07), ink, 0.60 * step(0.80, 0.05, p[:, 1]))
        d = np.abs(np.arctan2(p[:, 0], p[:, 2]))
        open_w = 0.30 + 0.05 * step(1.0, 0.0, p[:, 1])
        front = p[:, 2] > 0
        out = mix(out, weave(p, ink, 0.06), ((d < open_w) & front).astype(float))
        out = mix(out, red, 0.95 * ((np.abs(d - open_w) * (0.12 + 0.16 * step(1.0, 0.0, p[:, 1])) < 0.0095) & front))
        u = np.arctan2(p[:, 0], p[:, 2]) * 0.28
        out = mix(out, red * 0.8, 0.6 * (row_of(u, p[:, 1], 0.150, 0.050, 0.080, "cross") & (d > open_w + 0.05)))
        return mix(out, red, 0.95 * (p[:, 1] < 0.082 + 0.0 * d))
    who.add(robe.mesh([0.030, 0.08, 0.20, 0.36, 0.52, 0.68, 0.82, 0.93, 0.995], 44, top=False, tuck=0.012), robes, who.hem, name="robe")

    def chest(p, n):
        out = weave(p, plum, 0.07)
        w = 0.030 + 0.030 * step(1.05, 1.32, p[:, 1])
        d, front = np.abs(p[:, 0]), p[:, 2] > 0
        out = mix(out, weave(p, ink, 0.06), ((d < w) & front).astype(float))
        return mix(out, red, 0.95 * ((np.abs(d - w) < 0.0055) & front))
    who.add(body.mesh([0.94, 1.0, 1.06, 1.12, 1.18, 1.24, 1.29, 1.33, 1.375], 26), chest, who.trunk, name="bodice")
    lacing(who, body, 1.12, 1.24, 3, GOLD, 0.018)
    who.add(body.belt(0.985, 0.046, 0.013, 0.004), lambda p, n: worn(p, col("5a3524")), who.trunk, angle=40, name="belt")
    buckle(who, body, 0.0, 0.985, 0.056, 0.058, who.trunk, 0.020)
    # the collar: flames of red silk standing behind his head
    for az, tall, lean in ((0.95, 0.190, 0.085), (1.45, 0.250, 0.125), (1.95, 0.255, 0.115), (2.45, 0.225, 0.085)):
        out = v3(math.sin(az), 0, math.cos(az))
        root = v3(math.sin(az) * 0.112, 1.345, math.cos(az) * 0.100 - 0.012)
        who.add(sweep(curve([root, root + out * lean * 0.55 + v3(0, tall * 0.5, 0), root + out * lean * 1.2 + v3(0, tall, 0)], 6), [0.050, 0.062, 0.042, 0.002], [0.007, 0.007, 0.005, 0.001], 6, out=out), lambda p, n, out=out: mix(tiled(red, p), ink, 0.75 * step(0.0, 0.4, n @ out) + 0.0), who.one("Chest"), twin=True, angle=35, name="flame")
    # shoulders: three black blades each side, one over another
    for i, (y, long, up, fwd) in enumerate(((1.325, 0.215, 0.075, 0.045), (1.300, 0.205, 0.020, -0.015), (1.312, 0.200, 0.050, -0.075), (1.270, 0.165, -0.035, 0.030))):
        root = v3(0.075, y + 0.018, fwd * 0.5)
        path = curve([root, root + v3(long * 0.50, 0.018, fwd * 0.35), root + v3(long * 0.82, up * 0.45, fwd * 0.8), root + v3(long * 1.05, up + 0.02, fwd * 1.1)], 8)
        who.add(sweep(path, [0.060, 0.078, 0.066, 0.038, 0.002], [0.014, 0.018, 0.013, 0.007, 0.001], 6, out=(0.15, 1, 0)), lambda p, n: mix(weave(p, col("2c2733"), 0.05), col("6b6276"), 0.5 * step(0.24, 0.31, np.abs(p[:, 0]))), lambda p: {"Chest": 0.5, "Arm" + ("L" if p[0] > 0 else "R"): 0.5}, twin=True, angle=30, name="blade")
    flow = lambda a, y: 1 + 0.045 * np.sin(a * 5 + 1) * step(1.10, 0.85, y)
    edge = lambda p: 0.770 + 0.030 * np.sin(np.arctan2(p[:, 0] - who.sx - 0.045, p[:, 2]) * 1.0 + 1.6)

    def cuffs(p, n):
        out = mix(weave(p, plum, 0.07), ink, 0.35 * step(1.05, 0.80, p[:, 1]))
        d = p[:, 1] - 0.770
        return mix(mix(out, red, 0.95 * (d < 0.036)), red * 0.8, 0.8 * (np.abs(d - 0.052) < 0.0026))
    who.sleeve([[0.770, 0.092, 0.128, 0.048, -0.022], [0.84, 0.084, 0.112, 0.043, -0.016], [0.96, 0.068, 0.082, 0.036, -0.006], [1.10, 0.060, 0.066, 0.022], [1.22, 0.064, 0.070, 0.006], [1.305, 0.060, 0.066, -0.018], [1.340, 0.036, 0.040, -0.040], [1.35, 0.010, 0.010, -0.050]], plum, flow, 20, ys=[0.770, 0.795, 0.84, 0.90, 0.97, 1.04, 1.12, 1.21, 1.295, 1.33, 1.348], tuck=0.011, paint=cuffs, box=2.2)
    lining = Loft([[0.780, 0.078, 0.112, who.sx + 0.048, -0.022], [0.90, 0.054, 0.070, who.sx + 0.040, -0.010]])
    v, f = lining.mesh([0.780, 0.90], 16, bottom=False)
    who.add((v, [q[::-1] for q in f]), red * 0.62, who.arm, twin=True, name="lining")
    who.sleeve([[0.79, 0.026, 0.030, 0.040, 0.010], [0.90, 0.034, 0.037, 0.036, 0.004]], who.skin, None, 10, ys=[0.79, 0.90], name="wrist")
    who.hand(size=1.05)
    # the cloak, torn to points, red inside
    cloak = Loft([[0.10, 0.385, 0.330, 0, -0.040], [0.40, 0.335, 0.285, 0, -0.030], [0.80, 0.255, 0.215, 0, -0.020], [1.10, 0.212, 0.172, 0, -0.016], [1.26, 0.188, 0.148, 0, -0.012], [1.34, 0.130, 0.112, 0, -0.010]], 2.3, fold=lambda a, y: 1 + 0.045 * np.sin(a * 8 + 0.4) * step(1.15, 0.4, y))
    tears = np.array([0.10, 0.46, 0.16, 0.36, 0.08, 0.30, 0.05, 0.34, 0.07, 0.30, 0.08, 0.36, 0.16, 0.46, 0.10])
    ragged = lambda u: 0.06 + 0.72 * np.interp(u, np.linspace(0, 1, 15), tears) + 0.16 * np.abs(2 * u - 1) ** 3
    wide = lambda t: 1.02 + 0.10 * step(0.0, 0.8, t)
    who.add(cloak.panel(wide, lambda t: TAU - wide(t), ragged, 1.335, 0.0, 0.007, 29, 7), lambda p, n: mix(weave(p, hood * 0.85, 0.06), weave(p, red * 0.86, 0.06), (np.einsum("ij,ij->i", n, unit((p - v3(0, 0, -0.03)) * v3(1, 0, 1))) < 0).astype(float) * step(0.16, 0.42, p[:, 1])), who.dress, angle=60, name="cloak")
    who.boots("231c22", 1.0, tall=0.20, cuff=0, shaft=0.056, tris=320)
    return who


CAST = {"farmer": farmer, "basket_lady_a": lambda: basket_lady("a"), "basket_lady_b": lambda: basket_lady("b"), "basket_lady_c": lambda: basket_lady("c"), "blacksmith": blacksmith, "good_wizard": good_wizard, "evil_wizard": evil_wizard}
