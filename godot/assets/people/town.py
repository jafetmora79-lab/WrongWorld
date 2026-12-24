"""The rest of the valley, and Bodkin before and after."""
import faces
from body import *  # noqa: F403
from cast import beard_hold, collar, lacing
from wardrobe import *  # noqa: F403

DARKSKIN = dict(line="6d3027", tint="c25a3c")


def traveller():
    who = Body("traveller", "a26c47", big=1.08, down=0.032, shoulder=0.200)
    ochre, rust, hair = col("b0742f"), col("8a3f2c"), "2b2120"
    faces.face(who, "a56f49", (0.137, 0.156, 0.142), (0.112, 0.106, 0.114), (1.538, 0.014), (0.0165, 0.0170, 0.0170), eye=(0.050, 1.602), nose_at=1.574, nose_out=0.0170, mouth=1.529, ears=True, brow=hair, brows=(0.052, 1.639, 0.022, 0.0065, 0.0046, 0.0014, 0.5), blush=(0.080, 1.566, 0.022, 0.35), **DARKSKIN)
    who.neck(0.060, soft=True)
    faces.soft_beard(who, hair, faces.jaw_locks(who, 1.440, 0.98, 0.94, 5, r=0.032), faces.whiskers(who, 0.050, 0.020, 0.0110), (-0.16, 1.40, -0.08), (0.16, 1.63, 0.22), 800, beard_hold(1.48, 1.40), cheek=0.060)
    curls(who, hair)
    body = torso(who, 0.98, 0.97)

    def front(p, n):                                      # one side laid over the other, and sun on the shoulders
        out = mix(weave(p, ochre, 0.10), col("d0a066"), 0.35 * step(1.18, 1.38, p[:, 1]))
        d = p[:, 0] - 0.10 + (p[:, 1] - 1.0) * 0.30
        return mix(out, rust, 0.92 * ((np.abs(d) < 0.011) & (p[:, 2] > 0)))
    who.add(body.mesh(TRUNK, 28), front, who.trunk, name="shirt")

    def tail(p, n):
        out = mix(weave(p, ochre, 0.10), col("6d4a2a"), 0.55 * step(0.72, 0.58, p[:, 1] + 0.02 * noise(p * 40)))      # road dust
        return mix(out, rust, 0.92 * ((np.abs(p[:, 1] - 0.612 - 0.09 * (p[:, 0] + 0.2)) < 0.010) | ((np.abs(p[:, 0] - 0.108) < 0.010) & (p[:, 2] > 0))))
    skirt(who, tail, 0.585, 0.98, 0.97, 1.36)
    long_sleeve(who, lambda p, n: weave(p, ochre, 0.09), 0.98, cuff=rust)
    belt(who, body)
    faces.soft_hand(who, 1.06)
    scarf(who, rust, 2, 0.031, ends=((-0.5, 0.27),), stripe=col("c98a4a"))
    who.add(body.strap([[1.55, 0.95], [0.9, 1.06], [0.25, 1.19], [-0.45, 1.30], [-1.2, 1.352], [-1.9, 1.345], [-2.6, 1.26], [-3.4, 1.12], [-4.35, 0.97]], 0.036, 0.009, 0.006, 24), lambda p, n: worn(p, LEATHER), who.trunk, angle=45, name="strap")
    pouch(who, v3(0.232, 0.835, 0.030), (0.185, 0.165, 0.072), 78, "7a4a2b", who.one("Hips"), 0.62)
    who.add(sweep([v3(0.232, 0.93, -0.075), v3(0.232, 0.93, 0.03), v3(0.238, 0.93, 0.13)], 0.036, sides=9), lambda p, n: mix(weave(p, col("7d8a6a"), 0.08), CREAM, 0.7 * (np.abs(np.sin(p[:, 2] * 60 + 1.6)) > 0.93)), who.one("Hips"), name="blanket")
    who.trousers("4d4a40", 0.082, low=0.385, top=0.82, puff=0.0)
    who.boots("6b4528", 1.08, tall=0.42, shaft=0.074, cuff=0.060)
    return who


def old_man():
    who = Body("old_man", "e2b394", big=1.10, down=0.046, shoulder=0.180)
    who.short = False
    slate, deep, sand, hair = col("60707f"), col("3c4956"), col("b9a377"), "d3cbbb"
    faces.face(who, "e0b092", (0.138, 0.152, 0.141), (0.108, 0.108, 0.112), (1.540, 0.016), (0.0220, 0.0200, 0.0205), eye=(0.050, 1.600), half=(0.0125, 0.0150), nose_at=1.571, nose_out=0.0250, mouth=1.521, ears=True, brow=None, blush=(0.080, 1.566, 0.026, 0.55))
    who.neck(0.052, soft=True)
    c = who.c
    f = join(0.001, *[lock(curve([[x * a, y, who._front(who.head_shape, y, x * a) + 0.004] for a, y in ((0.022, 1.632), (0.052, 1.641), (0.088, 1.618))], 6), [0.0080, 0.0120, 0.0045], 0.8, c) for x in (-1, 1)])
    who.add(clay(f, v3(-0.12, 1.59, 0.04), v3(0.12, 1.67, 0.18), 0.0046, 260), col(hair), who.one("Head"), angle=180, ao=0, form=f, clean=True, name="brow")
    # a long beard that ends in two curls
    fs = [ell(v3(0, 1.490, 0.046), v3(0.108, 0.066, 0.092))]
    for a in (-1, -0.6, -0.2, 0.2, 0.6, 1):
        x = math.copysign(1, a)
        fs.append(lock(curve([[math.sin(a * 1.4) * 0.108, 1.565 - 0.050 * math.cos(a * 1.4), 0.026 + math.cos(a * 1.4) * 0.104], [math.sin(a * 1.4) * 0.110, 1.45, 0.040 + math.cos(a * 1.4) * 0.100], [a * 0.080, 1.31, 0.158 - 0.03 * a * a], [x * 0.030 + a * 0.012, 1.20 + 0.06 * abs(a), 0.176], [x * 0.050 + a * 0.010, 1.165 + 0.07 * abs(a), 0.186]], 11), [0.020, 0.036, 0.036, 0.026, 0.009], 0.62, v3(0, 1.40, -0.1)))
    faces.soft_beard(who, hair, fs, faces.whiskers(who, 0.074, 0.044, 0.0165), (-0.17, 1.10, -0.07), (0.17, 1.63, 0.25), 1150, beard_hold(1.50, 1.36), k=0.008, cheek=0.060)
    # what is left on top, brushed back from a high brow
    rows = [(0.16, 1.12), (0.75, 0.90), (1.25, 0.55)]
    faces.soft_hair(who, [faces.mass(who, 1.045)] + back_to(who, v3(0, 1.52, -0.150), rows, 0.044) + [lock(curve([who.on_head(x * 1.45, 0.45, 1.06), who.on_head(x * 1.75, 0.0, 1.16), who.on_head(x * 1.95, -0.55, 1.20)], 7), [0.034, 0.042, 0.014], 0.7, c) for x in (-1, 1)],
                    hair, (-0.23, 1.42, -0.24), (0.23, 1.87, 0.18), 1100, k=0.007, tone=0.05, window=faces.parted(who, 0.0, 1.748, 0.150, square=4.0))
    body = bodice(who, lambda p, n: mix(weave(p, slate, 0.08), sand, 0.9 * ((np.abs(np.abs(p[:, 0]) - 0.022 - 0.05 * step(1.15, 1.36, p[:, 1])) < 0.006) & (p[:, 2] > 0))), 1.12)
    gown(who, bordered(slate, deep, sand, kind="wave", tall=0.030, wide=0.050), 1.12, 0.94, 7)
    belt(who, body, colour=col("5f4430"))
    collar(who, CREAM, gap=0.3, r=0.066, y=1.342, tall=0.046, flare=0.026)
    # a second, shorter wrap over his shoulders against the wind
    l = Loft([[1.13, 0.262, 0.178, 0, -0.010], [1.21, 0.246, 0.172, 0, -0.010], [1.29, 0.232, 0.146, 0, -0.008], [1.345, 0.178, 0.116, 0, -0.004], [1.392, 0.090, 0.090]], 2.1, fold=lambda a, y: 1 + 0.028 * np.sin(a * 6 + 1) * step(1.32, 1.13, y))
    who.add(l.panel(0.42, TAU - 0.42, 1.13, 1.392, 0.0, 0.010, 29, 5), lambda p, n: mix(weave(p, deep * 1.1, 0.08), sand, 0.85 * (np.abs(p[:, 1] - 1.152) < 0.006)), lambda p: {"Chest": 1.0} if abs(p[0]) < 0.13 else {"Chest": 0.6, "Arm" + ("L" if p[0] > 0 else "R"): 0.4}, angle=60, name="cape")
    flow = lambda a, y: 1 + 0.040 * np.sin(a * 5 + 1) * step(1.10, 0.85, y)
    who.sleeve([[0.790, 0.082, 0.108, 0.048, -0.012], [0.86, 0.076, 0.096, 0.044, -0.008], [0.98, 0.066, 0.076, 0.035, -0.004], [1.12, 0.062, 0.068, 0.020], [1.22, 0.066, 0.072, 0.006], [1.305, 0.062, 0.068, -0.018], [1.340, 0.038, 0.042, -0.040], [1.35, 0.010, 0.010, -0.050]], slate, flow, 18, ys=[0.790, 0.815, 0.86, 0.93, 1.01, 1.09, 1.17, 1.25, 1.31, 1.338], tuck=0.010, paint=lambda p, n: mix(weave(p, slate, 0.08), sand, 0.92 * (p[:, 1] < 0.824)))
    who.sleeve([[0.79, 0.028, 0.032, 0.040, 0.010], [0.90, 0.036, 0.039, 0.036, 0.004]], None, None, 10, ys=[0.79, 0.90], paint=who.skin, name="wrist")
    faces.soft_hand(who, 1.02)
    # the stick he carved himself: a spiral up the shaft, a round head worn smooth
    x = -(who.sx + 0.046)
    path = curve([[x - 0.02, 0.015, 0.125], [x - 0.004, 0.25, 0.105], [x - 0.012, 0.48, 0.090], [x, 0.66, 0.066], [x, 0.765, 0.056]], 14)
    wood = col("8a5f39")

    def carved(p, n):
        a = np.arctan2(p[:, 0] - x, p[:, 2] - 0.08)
        return mix(worn(p, wood, 0.35), wood * 0.45, 0.8 * ((np.abs(np.modf(np.abs(p[:, 1] * 9 + a / TAU))[0] - 0.5) < 0.09) & (p[:, 1] > 0.30)))
    v, f = sweep(path, [0.0125, 0.015, 0.017, 0.018], sides=9)
    who.add((v, f), carved, who.one("HandR"), angle=60, name="carried")
    g = join(0.008, ell(v3(x, 0.785, 0.060), v3(0.034, 0.030, 0.034)), lock([[x, 0.735, 0.057], [x, 0.775, 0.058]], [0.021, 0.024]))
    who.add(clay(g, v3(x - 0.05, 0.70, 0.01), v3(x + 0.05, 0.83, 0.12), 0.006, 170), lambda p, n: worn(p, wood * 1.1, 0.4), who.one("HandR"), form=g, angle=180, name="carried")
    who.boots("4a3a2c", 0.98, tall=0.20, cuff=0, shaft=0.056, tris=320)
    return who


def shawl_lady():
    who = Body("shawl_lady", "966340", big=1.06, down=0.050, shoulder=0.170)
    who.short = False
    red, wine, gold, hair = col("a3452f"), col("6d2a24"), col("dba443"), "2a1f20"
    faces.face(who, "986541", (0.136, 0.158, 0.143), (0.108, 0.108, 0.114), (1.548, 0.016), (0.0135, 0.0100, 0.0125), eye=(0.050, 1.596), nose_at=1.564, nose_out=0.0075, ears=True, brow=hair, brows=(0.052, 1.641, 0.021, 0.0085, 0.0028, 0.0, 0.6), grin=(0.027, 0.0085, 0.0024), blush=(0.080, 1.558, 0.024, 0.45), **DARKSKIN)
    faces.soft_mouth(who, who.line)
    who.neck(0.048, soft=True)
    for x in (-1, 1):                                     # gold hoops
        a = np.linspace(0, TAU, 11)
        who.add(sweep(np.stack([np.full(11, x * 0.150), 1.520 + np.cos(a) * 0.020, np.sin(a) * 0.020 - 0.006], 1), 0.0042, sides=5, out=X), gold, who.one("Head"), ao=0.4, name="hoop")
    at = v3(0, 1.735, -0.175)
    faces.soft_hair(who, [faces.mass(who, 1.06, nape=False)] + back_to(who, at, [(0.14, 1.05), (0.62, 0.78), (1.10, 0.36), (1.6, -0.10)], 0.042) + bun(at, 0.072), hair, (-0.21, 1.42, -0.28), (0.21, 1.87, 0.20), 1500, k=0.006, tone=0.12, window=faces.parted(who, 0.0, 1.728, 0.144, square=2.8))
    body = bodice(who, lambda p, n: weave(p, red, 0.08), 1.02)
    gown(who, bordered(red, wine, gold, kind="flower", tall=0.050, wide=0.068, at=0.160), 1.02, 1.02, 8)
    belt(who, body, colour=col("5a3524"))
    shawl(who, gold, wine, 1.12, 1.0, 0.11, 2)
    button(who, v3(0.030, 1.330, 0.136), v3(0.2, 0.6, 1.0), 0.019, col("e8bd5c"))
    long_sleeve(who, lambda p, n: weave(p, red, 0.08), 0.80, cuff=gold)
    faces.soft_hand(who, 0.96)
    who.boots("3f2a22", 0.94, tall=0.20, cuff=0, shaft=0.056, tris=320)
    return who


def child_face(who, skin, brow, freckles=False, **k):
    dots = [(0.030, 1.574), (0.044, 1.566), (0.058, 1.575), (0.036, 1.556), (0.068, 1.562)]

    def spots(p, c):
        if not freckles:
            return c
        for x, y in dots:
            c = mix(c, col("b9744a"), 0.60 * step(0.0034, 0.0020, np.hypot(np.abs(p[:, 0]) - x, p[:, 1] - y)) * (p[:, 2] > 0.05))
        return c
    faces.face(who, skin, (0.146, 0.150, 0.144), (0.128, 0.098, 0.120), (1.552, 0.010), (0.0100, 0.0080, 0.0095), eye=(0.054, 1.585), half=(0.0150, 0.0205), nose_at=1.556, nose_out=0.0045, mouth=1.527, brow=brow, brows=(0.055, 1.632, 0.018, 0.0070, 0.0026, 0.0, 0.6), extra=spots, **k)


def boy():
    who = Body("boy", "f0c3a0", big=1.36, down=0.058, shoulder=0.182, blush=0.4)
    green, deep, hair = col("5f8f78"), col("3f6554"), "cf9a45"
    child_face(who, "f0c09c", "a8742e", True, ears=True, grin=(0.031, 0.0115, 0.0025), blush=(0.084, 1.552, 0.026, 0.50))
    faces.soft_mouth(who, who.line, 0.0180, 0.0180, 0.0045)
    who.neck(0.044, soft=True)
    at, c = who.on_head, who.c
    fs = [faces.mass(who, 1.055)] + faces.swept(who, 0.052, [(1.02, (0.50, 0.62), (1.05, 0.34), (1.45, 0.06), 1.30), (1.45, (1.20, 1.05), (1.75, 0.50), (2.10, 0.0), 1.45)], 0.040, k=1.06, flat=0.6, puff=0.05)
    for az, el, to in ((0.4, 1.35, 0.50), (3.0, 1.25, 0.30), (-2.0, 1.20, -0.45)):                                                 # what will not lie flat
        fs.append(lock(curve([at(az, el, 1.03), at(az + 0.1, el + 0.08, 1.20), at(az + to, el - 0.02, 1.34)], 6), [0.040, 0.030, 0.006], 0.7, c))
    faces.soft_hair(who, fs, hair, (-0.23, 1.42, -0.23), (0.23, 1.94, 0.21), 1400, k=0.009, tone=0.07, window=faces.parted(who, 0.052, 1.712, 0.148, square=2.3))
    # his brother's tunic: too wide, too long, sleeves pushed up
    body = torso(who, 1.12, 1.10)
    who.add(body.mesh(TRUNK, 28), lambda p, n: mix(weave(p, green, 0.10), CREAM, 0.95 * ((np.abs(p[:, 0]) < 0.030 * step(1.22, 1.38, p[:, 1])) & (p[:, 2] > 0))), who.trunk, name="shirt")
    lacing(who, body, 1.25, 1.31, 2, CREAM, 0.018)

    def tail(p, n):
        out = mix(weave(p, green, 0.10), deep, 0.45 * step(0.80, 0.52, p[:, 1]))
        a = np.arctan2(p[:, 0], p[:, 2]) * 0.22
        for s, y, c_, w in ((0.13, 0.66, "9a7448", 0.040), (-0.16, 0.76, "5d7590", 0.034)):         # patches, stitched on
            d = np.maximum(np.abs(a - s), np.abs(p[:, 1] - y))
            out = mix(out, weave(p, col(c_), 0.06), (d < w).astype(float))
            out = mix(out, CREAM, 0.9 * ((np.abs(d - w + 0.006) < 0.0022) & (np.abs(np.sin((a + p[:, 1]) * 260)) > 0.4)))
        return mix(out, CREAM * 0.9, 0.9 * (np.abs(p[:, 1] - 0.545) < 0.007))
    skirt(who, tail, 0.520, 1.12, 1.10, 1.42)
    who.add(body.strap([[a, 0.985 + 0.004 * math.sin(a * 5)] for a in np.linspace(0, TAU, 9)], 0.022, 0.012, 0.006, 28), lambda p, n: mix(tiled(col("b99258"), p), col("7d5a30"), 0.6 * (np.sin((p[:, 1] + np.arctan2(p[:, 0], p[:, 2]) * 0.15) * 420) > 0.3)), who.trunk, angle=60, name="rope")
    rolled_sleeve(who, green, 1.02)
    faces.soft_hand(who, 1.02)
    collar(who, CREAM, gap=0.55, r=0.074, y=1.348, tall=0.040, flare=0.030)
    who.trousers("7a6347", 0.080, low=0.235, top=0.82, puff=0.10)
    who.boots("6d4a2c", 1.16, tall=0.27, shaft=0.070, cuff=0.045)
    return who


def cap_man():
    who = Body("cap_man", "d9a27c", big=1.08, down=0.036, shoulder=0.206)
    wine, dark, gold, hair = col("7c3d42"), col("4d272c"), col("d0a550"), "38281f"
    faces.face(who, "dca67f", (0.139, 0.152, 0.141), (0.132, 0.102, 0.120), (1.528, 0.010), (0.0200, 0.0165, 0.0180), eye=(0.050, 1.600), half=(0.0130, 0.0172), nose_at=1.574, nose_out=0.0190, mouth=1.518, ears=True, k=0.08, brow=hair, brows=(0.052, 1.640, 0.022, 0.0085, 0.0050, 0.0, 0.5), blush=(0.084, 1.560, 0.026, 0.52))
    # the moustache comes into a room before he does
    c, my = who.c, who.mouth[1]
    pts = []
    for x in (-1, 1):
        path = [[x * a, y, who._front(who.head_shape, min(y, 1.56), x * min(a, 0.10)) + o] for a, y, o in ((0.003, my + 0.029, 0.010), (0.034, my + 0.024, 0.012), (0.068, my + 0.010, 0.010), (0.098, my + 0.014, 0.010), (0.112, my + 0.036, 0.014))]
        pts.append(lock(curve(path, 11), [0.0130, 0.0185, 0.0150, 0.0085, 0.0035], 0.85, c))
    faces.soft_mouth(who, who.line)
    faces.soft_hair(who, pts, hair, (-0.15, 1.48, 0.02), (0.15, 1.60, 0.22), 480, k=0.003, h=0.0050, name="tash", tone=0.10)
    who.neck(0.066, soft=True)
    faces.soft_hair(who, [faces.mass(who, 1.09)] + faces.swept(who, -0.040, [(1.00, (0.55, 0.70), (1.10, 0.40), (1.45, 0.05), 1.2)], 0.038, k=1.06, flat=0.55, puff=0.03) + [lock([who.on_head(x * 1.42, 0.25, 1.02), who.on_head(x * 1.36, -0.15, 1.04), who.on_head(x * 1.30, -0.42, 1.02)], [0.028, 0.024, 0.012], 0.6, c) for x in (-1, 1)], hair, (-0.19, 1.42, -0.2), (0.19, 1.83, 0.17), 600, k=0.010, tone=0.05, window=faces.parted(who, -0.040, 1.712, 0.146, square=3.0))
    # the flat cap, pulled to one side
    tip, up = turned(x=-6, z=-7), v3(0.004, 1.728, -0.006)
    cloth = col("5a4549")
    f = join(0.03, ell(v3(0.006, 0.046, -0.010), v3(0.196, 0.056, 0.192)), ell(v3(0.0, 0.010, 0.0), v3(0.158, 0.050, 0.160)))
    v, q = clay(lambda p: np.maximum(f(p), -0.010 - p[:, 1]), v3(-0.22, -0.02, -0.22), v3(0.22, 0.13, 0.20), 0.0085, 560)

    def tweed(p, n):
        s = np.arctan2(p[:, 0], p[:, 2])
        return mix(weave(p, cloth, 0.16, 0.6), cloth * 0.55, 0.65 * step(0.03, 0.012, np.abs(np.sin(s * 4))))
    who.add((v @ tip.T + up, q), tweed, who.one("Head"), angle=60, name="cap")
    who.add(block((0.034, 0.020, 0.034), up + tip @ v3(0.006, 0.104, -0.010), bevel=0.008), cloth * 0.7, who.one("Head"), name="capknob")
    a = np.linspace(-0.92, 0.92, 11)
    rim = lambda r, y: np.stack([np.sin(a) * r, np.full(11, y) - 0.02 * (r > 0.17) * np.cos(a), np.cos(a) * r + (0.030 * np.cos(a) if r > 0.17 else 0)], 1) @ tip.T + up
    sheet = lambda dy: np.stack([rim(0.215, 0.000 + dy), rim(0.190, 0.004 + dy), rim(0.150, 0.004 + dy)])
    who.add(slab(sheet(0.006), sheet(-0.006)), lambda p, n: weave(p, cloth * 0.72, 0.10), who.one("Head"), angle=50, name="visor")
    # a coat somebody measured him for
    body = torso(who, 1.06, 1.06)
    seam = lambda p: (np.abs(p[:, 0] - 0.006) < 0.0035) & (p[:, 2] > 0)
    who.add(body.mesh(TRUNK, 28), lambda p, n: mix(mix(weave(p, wine, 0.06), gold, 0.0 * p[:, 0]), dark * 0.6, 0.85 * seam(p)), who.trunk, name="coat")

    def tail(p, n):
        out = mix(weave(p, wine, 0.06), dark, 0.45 * step(0.85, 0.42, p[:, 1]))
        out = mix(out, dark * 0.5, 0.9 * ((np.abs(p[:, 0]) < 0.005 + 0.012 * step(0.9, 0.45, p[:, 1])) & (p[:, 2] > 0)))
        return mix(out, gold, 0.92 * (np.abs(p[:, 1] - 0.462) < 0.0065))
    skirt(who, tail, 0.435, 1.06, 1.06, 1.36, 6)
    for x in (-1, 1):
        for y in (1.045, 1.105):
            q = body.at(x * 0.30, y, 0.002)
            button(who, q, body.at(x * 0.30, y, 0.03) - q)
        who.add(body.panel(0.07 if x > 0 else (lambda t: -0.12 - 0.50 * t), (lambda t: 0.12 + 0.50 * t) if x > 0 else -0.07, 1.150, 1.350, 0.003, 0.008, 5, 7), lambda p, n: weave(p, dark, 0.06), who.trunk, angle=60, name="lapel")
    belt(who, body, colour=col("3d2a22"))
    long_sleeve(who, lambda p, n: weave(p, wine, 0.06), 1.02, cuff=dark)
    collar(who, CREAM, gap=0.30, r=0.082, y=1.350, tall=0.050, flare=0.020)
    faces.soft_hand(who, 1.06)
    who.trousers("4a4038", 0.080, low=0.345, top=0.82)
    who.boots("2f2320", 1.06, tall=0.375, shaft=0.074, cuff=0.030)
    return who


def old_lady():
    who = Body("old_lady", "ecc2a2", big=1.12, down=0.062, shoulder=0.166)
    who.short = False
    plum, deep, oat, hair = col("826e90"), col("55455f"), col("dccda9"), "b9b1a6"
    faces.face(who, "ecc0a0", (0.142, 0.148, 0.142), (0.128, 0.104, 0.120), (1.540, 0.012), (0.0165, 0.0135, 0.0150), eye=(0.050, 1.592), half=(0.0128, 0.0155), nose_at=1.560, nose_out=0.0130, mouth=1.524, brow="8f877d", brows=(0.052, 1.627, 0.019, 0.0085, 0.0030, 0.0, 0.6), grin=(0.027, 0.0095, 0.0021), blush=(0.082, 1.552, 0.030, 0.62))
    faces.soft_mouth(who, who.line)
    who.neck(0.050, soft=True)
    faces.soft_hair(who, [faces.mass(who, 1.055)] + faces.swept(who, 0.0, [(1.05, (0.62, 0.72), (1.30, 0.20), (1.80, -0.25), 1.2)], 0.038, k=1.05, flat=0.55, puff=0.03), hair, (-0.21, 1.42, -0.21), (0.21, 1.85, 0.20), 800, k=0.008, tone=0.06, window=faces.parted(who, 0.0, 1.718, 0.142))
    # the mob cap: a full crown, a ribbon, a frill all round
    tip, up = turned(x=-15), v3(0, 1.690, -0.020)
    put = lambda g: (g[0] @ tip.T + up, g[1])
    crown = Loft([[0.0, 0.166, 0.168], [0.045, 0.192, 0.194], [0.100, 0.178, 0.180], [0.142, 0.112, 0.114], [0.152, 0.030, 0.030]], 2.0, fold=lambda a, y: 1 + 0.030 * np.sin(a * 13) * step(0.14, 0.03, y))
    who.add(put(crown.mesh([0.0, 0.02, 0.05, 0.085, 0.115, 0.140, 0.151], 40, bottom=False)), lambda p, n: weave(p, CREAM, 0.03), who.one("Head"), angle=70, name="mobcap")
    frill = Loft([[-0.040, 0.198, 0.200], [-0.020, 0.182, 0.184], [0.004, 0.165, 0.167]], 2.0, fold=lambda a, y: 1 + 0.075 * np.sin(a * 17) * step(0.004, -0.036, y))
    v, q = frill.mesh([-0.040, -0.022, 0.002], 68, top=False, bottom=False)
    who.add(put((v, q)), lambda p, n: mix(weave(p, CREAM, 0.02), plum, 0.75 * (np.linalg.norm((p - up) @ tip * v3(1, 0, 1), axis=1) > 0.196)), who.one("Head"), angle=70, name="frill")
    who.add(put(crown.belt(0.006, 0.022, 0.006, sides=30)), plum, who.one("Head"), angle=40, name="ribbon")
    body = bodice(who, lambda p, n: weave(p, plum, 0.07), 1.18)
    l = gown(who, bordered(plum, deep, oat, kind="flower", tall=0.044, wide=0.066, at=0.156), 1.18, 0.98, 8, apron=True)

    def pinny(p, n):
        out = weave(p, oat, 0.025)
        a, y = np.arctan2(p[:, 0], p[:, 2]) * 0.30, p[:, 1]
        out = mix(out, deep, 0.75 * (((np.abs(y - 0.262) < 0.003) | (np.abs(y - 0.300) < 0.003)) & (y < 0.9)))
        pocket = np.maximum(np.abs(a - 0.075) - 0.052, np.abs(y - 0.66) - 0.055)
        out = mix(out, weave(p, oat * 0.90, 0.03), (pocket < 0).astype(float))
        return mix(out, deep, 0.8 * (np.abs(pocket) < 0.0028))
    apron(who, l, body, pinny, 0.92, 0.215, 0.70)
    who.add(body.belt(0.985, 0.034, 0.012, 0.008), lambda p, n: weave(p, oat * 0.92, 0.04), who.trunk, angle=40, name="belt")
    bow(who, body, oat, size=1.15)
    # a little knitted wrap over rounded shoulders
    button(who, v3(0.030, 1.330, 0.136), v3(0.2, 0.6, 1.0), 0.015, CREAM)
    shawl(who, col("b7a3b4"), deep, 1.20, 1.0, 0.055, 1)
    long_sleeve(who, lambda p, n: weave(p, plum, 0.07), 0.88, cuff=CREAM)
    faces.soft_hand(who, 0.96)
    who.boots("3c3034", 0.96, tall=0.20, cuff=0, shaft=0.056, tris=320)
    return who


def vest_man():
    who = Body("vest_man", "c88d63", big=1.05, down=0.040, shoulder=0.218)
    forest, linen, moss, hair = col("52664a"), col("e0d3b2"), col("68704a"), "4b2f1f"
    shade = col("8d6248")

    def stubble(p, c):
        return mix(c, shade, 0.42 * step(1.552, 1.520, p[:, 1] - 0.45 * np.maximum(np.abs(p[:, 0]) - 0.06, 0)) * step(0.0, 0.05, p[:, 2]))
    faces.face(who, "ca9066", (0.136, 0.154, 0.140), (0.122, 0.106, 0.114), (1.528, 0.014), (0.0145, 0.0180, 0.0160), eye=(0.050, 1.598), nose_at=1.570, nose_out=0.0150, mouth=1.523, ears=True, k=0.065, chin=(1.445, 0.078, 0.032), brow=hair, brows=(0.052, 1.636, 0.023, 0.0040, 0.0052, 0.0012, 0.45), grin=(0.028, 0.0085, 0.0024), line="83443a", extra=stubble, blush=(0.080, 1.566, 0.022, 0.32), tint="cc6448")
    faces.soft_mouth(who, who.line)
    who.neck(0.066, soft=True)
    at, c = who.on_head, who.c
    fs = [faces.mass(who, 1.095)] + faces.swept(who, 0.050, [(0.98, (0.55, 0.86), (1.20, 0.52), (1.60, 0.10), 1.35), (1.42, (1.25, 1.12), (1.85, 0.60), (2.20, 0.0), 1.55)], 0.040, k=1.06, flat=0.62, puff=0.085)
    for x in (-1, 1):
        for az, top, low in ((1.45, 0.45, -0.32), (2.10, 0.45, -0.50), (2.80, 0.45, -0.62)):
            fs.append(lock(curve([at(x * az, top, 1.05), at(x * az, 0.0, 1.08), at(x * az, low, 1.05)], 6), [0.044, 0.048, 0.024], 0.55, c))
    faces.soft_hair(who, fs, hair, (-0.21, 1.42, -0.22), (0.21, 1.90, 0.20), 1400, k=0.008, tone=0.08, window=faces.parted(who, 0.050, 1.728, 0.143, square=3.2))
    body = torso(who, 0.94, 0.96)
    who.add(body.mesh(TRUNK, 28), lambda p, n: mix(weave(p, linen, 0.05), linen * 0.6, 0.8 * ((np.abs(p[:, 0]) < 0.004) & (p[:, 2] > 0) & (p[:, 1] > 1.18))), who.trunk, name="shirt")
    skirt(who, lambda p, n: mix(weave(p, linen, 0.05), linen * 0.7, 0.5 * step(0.78, 0.66, p[:, 1])), 0.665, 0.94, 0.96, 1.26)
    low = Loft([[0.80, 0.196, 0.172, 0, 0.008], [0.90, 0.176, 0.154, 0, 0.008]] + [r.tolist() for r in body.rows if r[0] > 0.95], 2.3)
    vest(who, body, forest * 0.9, 0.44, 0.825, 1.350, 0.014, edge=col("b3a267"), lower=low)
    for x in (-1, 1):
        for y in (1.06, 1.12, 1.18):
            q = body.at(x * 0.52, y, 0.024)
            button(who, q, body.at(x * 0.52, y, 0.05) - q, 0.0095, col("b98a4a"))
    lacing(who, body, 1.27, 1.31, 2, col("7a5232"), 0.016)
    belt(who, body, tall=0.052, colour=LEATHER * 0.8)
    pouch(who, v3(-0.168, 0.905, 0.112), (0.098, 0.112, 0.050), -52, "7a4a2b", who.one("Hips"))
    rolled_sleeve(who, linen, 1.02, bracer=LEATHER * 0.8)
    faces.soft_hand(who, 1.12)
    collar(who, linen, gap=0.46, r=0.084, y=1.350, tall=0.046, flare=0.034)
    who.trousers("68704a", 0.080, low=0.345, top=0.82)
    who.boots("6a4429", 1.08, tall=0.375, shaft=0.074)
    return who


def blonde_lady():
    who = Body("blonde_lady", "f3cbae", big=1.04, down=0.040, shoulder=0.160)
    who.short = False
    rose, deep, cream, hair = col("a87484"), col("74475a"), col("efe0c4"), "d9a94e"
    faces.face(who, "f3c8aa", (0.133, 0.160, 0.141), (0.098, 0.110, 0.108), (1.550, 0.018), (0.0100, 0.0090, 0.0105), eye=(0.049, 1.598), half=(0.0138, 0.0200), nose_at=1.566, nose_out=0.0060, mouth=1.534, brow="a97a32", brows=(0.051, 1.643, 0.019, 0.0062, 0.0023, 0.0010, 0.6), grin=(0.021, 0.0065, 0.0022), blush=(0.076, 1.560, 0.025, 0.45), chin=(1.462, 0.076, 0.026))
    faces.soft_mouth(who, who.line)
    who.neck(0.046, soft=True)
    rows = [(1.12, 0.044, 1.150, 0.112, 0.128, 0.014), (1.70, 0.052, 1.17, 0.158, 0.000, 0.012), (2.30, 0.056, 1.13, 0.112, -0.150, 0.010), (2.95, 0.056, 1.10, 0.035, -0.180, 0.004)]
    falling(who, hair, rows, 1700, faces.parted(who, 0.030, 1.732, 0.130, low=1.40, square=2.2), top=faces.swept(who, 0.030, [(1.10, (0.62, 0.74), (1.10, 0.20), (1.35, -0.30), 1.25), (1.45, (1.25, 1.05), (1.75, 0.45), (2.1, -0.15), 1.4)], 0.040, k=1.06, flat=0.5, puff=0.045), low=1.06)
    body = bodice(who, lambda p, n: mix(weave(p, rose, 0.05), cream, 0.92 * (np.abs(p[:, 1] - 1.318 + 0.03 * (p[:, 2] > 0) * step(0.10, 0.0, np.abs(p[:, 0]))) < 0.007)), 0.98)
    gown(who, bordered(rose, deep, cream, kind="wave", tall=0.030, wide=0.050, much=0.05), 0.98, 1.0, 11)
    # the sash, tied at her side with long ends
    who.add(body.belt(0.985, 0.058, 0.012, 0.004), lambda p, n: mix(weave(p, cream, 0.03), cream * 0.7, 0.6 * (np.abs(np.sin(p[:, 1] * 160)) > 0.96)), who.trunk, angle=40, name="sash")
    q = body.at(0.75, 0.985, 0.020)
    for x, long in ((-0.022, 0.30), (0.020, 0.38)):
        path = curve([q, q + v3(x * 0.6, -0.08, 0.030), q + v3(x * 1.4 + 0.018, -long * 0.6, 0.066), q + v3(x * 1.6 + 0.030, -long, 0.092)], 7)
        who.add(band(path, [[0.6, 0.2, 0.8]] * 7, np.linspace(0.020, 0.044, 7), 0.006), lambda p, n: weave(p, cream, 0.03), who.hem, angle=60, name="sashend")
    g = join(0.006, ell(q, v3(0.026, 0.022, 0.018)))
    who.add(clay(g, q - 0.04, q + 0.04, 0.007, 90), cream, who.trunk, form=g, angle=180, name="knot")
    long_sleeve(who, lambda p, n: weave(p, rose, 0.05), 0.78, cuff=cream, puff=0.02)
    faces.soft_hand(who, 0.90)
    who.boots("5a3c34", 0.90, tall=0.20, cuff=0, shaft=0.054, tris=320)
    return who


def scarf_lady():
    who = Body("scarf_lady", "dda781", big=1.06, down=0.036, shoulder=0.172)
    who.short = False
    olive, earth, cream, hair = col("77864c"), col("7d683f"), col("e7d7a8"), "63371f"
    faces.face(who, "dfa983", (0.140, 0.154, 0.143), (0.122, 0.102, 0.116), (1.550, 0.012), (0.0125, 0.0115, 0.0120), eye=(0.052, 1.594), nose_at=1.562, nose_out=0.0080, ears=True, brow=hair, brows=(0.054, 1.637, 0.021, 0.0055, 0.0036, -0.0010, 0.5), grin=(0.030, 0.0100, 0.0024), blush=(0.082, 1.556, 0.026, 0.52))
    faces.soft_mouth(who, who.line)
    who.neck(0.050, soft=True)
    curls(who, hair, 0.046, 30, faces.parted(who, 0.0, 1.720, 0.146, square=2.8), 2300, more=bun(v3(0.0, 1.835, -0.110), 0.068) + [ell(v3(x * 0.128, y, 0.066), v3(0.019, 0.022, 0.019)) for x, y in ((-1, 1.585), (1, 1.585), (1, 1.552))])
    body = bodice(who, lambda p, n: weave(p, olive, 0.09), 1.06)
    gown(who, bordered(earth, earth * 0.6, cream, kind="cross", tall=0.040, wide=0.060, at=0.155, much=0.10), 1.06, 1.0, 8)
    belt(who, body)
    rolled_sleeve(who, olive, 0.88)
    for y in (0.835, 0.856):
        ring = Loft([[y - 0.01, 0.036, 0.040, who.sx + 0.040, 0.009], [y + 0.01, 0.037, 0.041, who.sx + 0.040, 0.009]])
        who.add(ring.belt(y, 0.011, 0.006, 0.001, 12), GOLD if y > 0.84 else col("a5503c"), who.arm, twin=True, name="bangle")
    faces.soft_hand(who, 0.98)
    scarf(who, cream, 3, 0.030, 1.384, 0.092, ends=((0.42, 0.30), (0.75, 0.22)), stripe=col("b5673a"))
    who.boots("4d3626", 0.96, tall=0.20, cuff=0, shaft=0.056, tris=320)
    return who


def girl():
    who = Body("girl", "a87250", big=1.36, down=0.062, shoulder=0.158)
    who.short = False
    sun, deep, brick, hair = col("cf9743"), col("94612a"), col("8d4538"), "31241f"
    child_face(who, "a9734f", hair, grin=(0.029, 0.0105, 0.0025), blush=(0.084, 1.552, 0.026, 0.45), **DARKSKIN)
    faces.soft_mouth(who, who.line, 0.0165, 0.0170, 0.0040)
    who.neck(0.040, soft=True)
    fs = [faces.mass(who, 1.055)] + faces.swept(who, 0.0, [(1.05, (0.55, 0.74), (1.10, 0.34), (1.45, 0.02), 1.25), (1.45, (1.25, 1.10), (1.80, 0.55), (2.10, 0.05), 1.5)], 0.038, k=1.05, flat=0.5, puff=0.03)
    faces.soft_hair(who, fs, hair, (-0.21, 1.42, -0.21), (0.21, 1.87, 0.20), 1000, k=0.007, tone=0.12, window=faces.parted(who, 0.0, 1.722, 0.144))
    # two big puffs, tied with red
    for x in (-1, 1):
        at = v3(x * 0.178, 1.735, -0.050)
        i = np.arange(16) + 0.5
        u, t = 1 - 2 * i / 16, i * 2.39996
        w = np.sqrt(1 - u * u)
        puff = [ell(at, v3(0.066, 0.066, 0.066))] + [ell(at + q * 0.054, v3(0.028, 0.028, 0.028)) for q in np.stack([w * np.sin(t), u, w * np.cos(t)], 1)]
        faces.soft_hair(who, puff, hair, at - 0.11, at + 0.11, 480, k=0.007, tone=0.14, h=0.0070, name="tail")
        q = v3(x * 0.128, 1.712, -0.040)
        f = join(0.004, ell(q, v3(0.018, 0.034, 0.034)), *[ell(q + v3(x * 0.004, s * 0.040, 0.030), v3(0.012, 0.024, 0.018), turned(x=s * 30)) for s in (-1, 1)])
        who.add(clay(f, q - 0.08, q + 0.08, 0.0075, 150), brick * 1.2, who.one("Head"), form=f, angle=180, clean=True, name="ties")
    body = bodice(who, lambda p, n: mix(weave(p, sun, 0.08), CREAM, 0.95 * (np.abs(p[:, 1] - 1.310) < 0.009)), 1.02)
    gown(who, bordered(sun, deep, brick, kind="flower", tall=0.052, wide=0.074, at=0.190, edge=0.140, ink=CREAM), 1.02, 0.88, 7, low=0.080)
    who.add(body.belt(0.985, 0.040, 0.011, 0.004), lambda p, n: weave(p, brick, 0.05), who.trunk, angle=40, name="belt")
    bow(who, body, brick, size=1.4)
    puff = lambda a, y: 1 + 0.050 * np.sin(a * 6 + 1) * step(1.10, 1.16, y)
    who.sleeve([[1.350, 0.010, 0.012, -0.045], [1.338, 0.040, 0.044, -0.034], [1.305, 0.066, 0.072, -0.010], [1.23, 0.078, 0.084, 0.008], [1.16, 0.076, 0.082, 0.018], [1.11, 0.052, 0.055, 0.024]], sun, puff, 18, ys=[1.11, 1.125, 1.15, 1.19, 1.23, 1.27, 1.305, 1.33, 1.345], paint=lambda p, n: mix(weave(p, sun, 0.08), brick, 0.9 * (p[:, 1] < 1.128)))
    who.sleeve([[0.79, 0.030, 0.034, 0.041, 0.010], [0.90, 0.037, 0.040, 0.036, 0.004], [1.02, 0.042, 0.045, 0.030], [1.14, 0.044, 0.047, 0.020]], None, None, 12, ys=[0.79, 0.87, 0.95, 1.04, 1.14], paint=who.skin, name="forearm")
    faces.soft_hand(who, 0.94)
    who.boots("5f3a28", 1.05, tall=0.22, cuff=0.030, shaft=0.060, tris=360)
    return who


def headscarf_lady():
    who = Body("headscarf_lady", "e6b898", big=1.07, down=0.046, shoulder=0.174)
    who.short = False
    pine, deep, gold, red, cream = col("5f8270"), col("3c5548"), col("d9bf82"), col("ad5540"), col("e7dbbd")
    faces.face(who, "e7b897", (0.138, 0.154, 0.143), (0.126, 0.106, 0.118), (1.544, 0.012), (0.0140, 0.0115, 0.0130), eye=(0.050, 1.594), half=(0.0132, 0.0178), nose_at=1.562, nose_out=0.0090, mouth=1.529, brow="6d4a2c", brows=(0.052, 1.636, 0.020, 0.0060, 0.0032, 0.0, 0.55), grin=(0.025, 0.0075, 0.0022), blush=(0.082, 1.556, 0.027, 0.55))
    faces.soft_mouth(who, who.line)
    who.neck(0.052, soft=True)
    hair = "7c5836"
    faces.soft_hair(who, [faces.mass(who, 1.04)] + faces.swept(who, 0.015, [(1.02, (0.55, 0.70), (1.00, 0.20), (1.15, -0.25), 1.15)], 0.036, k=1.04, flat=0.45, puff=0.02), hair, (-0.20, 1.42, -0.20), (0.20, 1.84, 0.20), 700, k=0.010, tone=0.08, window=faces.parted(who, 0.015, 1.716, 0.132))
    # the scarf over it: down past the ears, crossed under the chin, a tail behind
    win = faces.parted(who, 0.0, 1.752, 0.146, low=1.36, square=2.6)
    c = who.c
    hood = join(0.03, ell(c + v3(0, 0.008, -0.014), who.skull * 1.135), ell(v3(0, 1.52, -0.055), v3(0.124, 0.110, 0.108)), *[lock(curve([who.on_head(x * 1.25, 0.05, 1.10), [x * 0.128, 1.50, 0.030], [x * 0.080, 1.425, 0.070], [x * 0.018, 1.402, 0.104]], 8), [0.040, 0.034, 0.026, 0.020], 0.6, c) for x in (-1, 1)])
    tail = lock(curve([[0, 1.62, -0.150], [0, 1.47, -0.160], [0, 1.33, -0.175], [0, 1.22, -0.185]], 8), [0.10, 0.105, 0.070, 0.010], 0.28, v3(0, 1.45, 0.4))
    f = join(0.012, cut(0.010, hood, win), tail)

    def cloth(p, n):
        out = weave(p, red, 0.06)
        out = mix(out, red * 0.62, 0.45 * faces.grooves([hood, tail], 0.010)(p))
        d = win(p)
        a = np.arctan2(p[:, 0], p[:, 2])
        out = mix(out, gold, 0.92 * ((d > 0.006) & (d < 0.012) & (p[:, 1] > 1.47)))
        el = np.arcsin(np.clip((p[:, 1] - c[1]) / 0.19, -1, 1))
        dots = np.hypot((np.modf(np.abs(a * 3.2 + np.floor(el * 4.5) * 0.5))[0] - 0.5) * 0.30, (np.modf(np.abs(el * 4.5))[0] - 0.5) * 0.24)
        return mix(out, cream, 0.90 * step(0.050, 0.036, dots) * (d > 0.022))
    who.add(clay(f, v3(-0.21, 1.18, -0.25), v3(0.21, 1.88, 0.20), 0.0072, 1300), cloth, lambda p: {"Head": float(step(1.33, 1.46, p[1])), "Chest": 1 - float(step(1.33, 1.46, p[1]))}, form=f, angle=180, fine=1.3, name="kerchief")
    g = join(0.006, ell(v3(0, 1.398, 0.110), v3(0.022, 0.018, 0.016)), *[lock([[x * 0.006, 1.396, 0.112], [x * 0.030, 1.350, 0.128], [x * 0.050, 1.290, 0.150]], [0.010, 0.020, 0.012], 0.45, [[0, 0.3, 1.0]] * 3) for x in (-1, 1)])
    who.add(clay(g, v3(-0.08, 1.26, 0.07), v3(0.08, 1.43, 0.19), 0.0065, 260), lambda p, n: weave(p, red, 0.05), who.one("Chest"), form=g, angle=180, name="knot")
    body = bodice(who, lambda p, n: weave(p, pine, 0.08), 1.08)
    l = gown(who, bordered(pine, deep, gold, kind="cross", tall=0.036, wide=0.060), 1.08, 1.0, 9, apron=True)

    def pinny(p, n):
        out = weave(p, cream, 0.022)
        a, y = np.arctan2(p[:, 0], p[:, 2]) * 0.30, p[:, 1]
        out = mix(out, red, 0.88 * (row_of(a, y, 0.270, 0.060, 0.076, "star") | (np.abs(y - 0.222) < 0.003) | (np.abs(y - 0.316) < 0.003)))
        side = np.abs(np.abs(a) - 0.186)
        out = mix(out, pine, 0.85 * ((side < 0.0045) & (y < 0.93) & (y > 0.33)))
        return mix(out, red, 0.8 * (row_of(a, y, 1.170, 0.026, 0.030, "cross")))
    apron(who, l, body, pinny, 0.70, 0.185, 0.56)
    belt(who, body, tall=0.036)
    bow(who, body, cream)
    long_sleeve(who, lambda p, n: weave(p, pine, 0.08), 0.88, cuff=gold)
    faces.soft_hand(who, 0.96)
    who.boots("46342a", 0.96, tall=0.20, cuff=0, shaft=0.056, tris=320)
    return who


# ---------- Bodkin ----------

PURPLE, OLDGOLD, MOLE = "6f5487", "cf9f4c", (0.056, 1.548)


def mole(p, c):
    return mix(c, col("5a3425"), 0.9 * step(0.0050, 0.0030, np.hypot(p[:, 0] - MOLE[0], p[:, 1] - MOLE[1])) * (p[:, 2] > 0.05))


def bodkin():
    who = Body("bodkin", "d2a887", big=1.16, down=0.036, shoulder=0.196)
    purple, deep, hide, mustard, hair = col(PURPLE), col("46355a"), col("80552f"), col("cf9f3f"), "a69d8f"
    # one brow up, a nose with a story, a grin that goes further on one side
    faces.face(who, "d4a986", (0.140, 0.150, 0.142), (0.120, 0.112, 0.116), (1.530, 0.014), (0.0215, 0.0270, 0.0230), eye=(0.051, 1.602), half=(0.0142, 0.0180), nose_at=1.566, nose_out=0.0270, mouth=1.512, ears=True, k=0.075, chin=(1.440, 0.082, 0.032), brow=None, grin=(0.036, 0.0130, 0.0025), blush=(0.084, 1.560, 0.026, 0.50),
               extra=lambda p, c: mole(p, mix(c, who.line, 0.6 * arc_fold(p))))
    faces.soft_mouth(who, who.line, 0.0200, 0.0170, 0.0045)
    who.neck(0.056, soft=True)
    c = who.c
    f = join(0.001, *[lock(curve([[x * a, y + up, who._front(who.head_shape, y + up, x * a) + 0.004] for a, y in ((0.020, 1.634), (0.050, 1.646), (0.086, 1.630))], 6), [0.0075, 0.0115, 0.0040], 0.8, c) for x, up in ((-1, 0.000), (1, 0.014))])
    who.add(clay(f, v3(-0.12, 1.60, 0.04), v3(0.12, 1.69, 0.18), 0.0046, 260), col(hair) * 0.9, who.one("Head"), angle=180, ao=0, form=f, clean=True, name="brow")
    # thin grey wisps, longest at the sides
    fs = [faces.mass(who, 1.04)]
    for x in (-1, 1):
        for az, low, out in ((1.28, 1.42, 0.150), (1.62, 1.36, 0.172), (2.15, 1.38, 0.150)):
            fs.append(lock(curve([who.on_head(x * az, 0.35, 1.04), who.on_head(x * az, -0.10, 1.12), [x * out * math.sin(az), 1.50, 0.13 * math.cos(az)], [x * (out * math.sin(az) + 0.022), low, 0.15 * math.cos(az) + 0.012]], 9), [0.030, 0.034, 0.028, 0.006], 0.62, c))
    faces.soft_hair(who, fs, hair, (-0.24, 1.32, -0.22), (0.24, 1.84, 0.18), 950, k=0.007, tone=0.07, hold=lambda p: {"Head": 1.0}, window=faces.parted(who, 0.0, 1.76, 0.144, low=1.25, square=5.0))
    # a big soft cap, sliding off to one side
    tip, up = turned(x=-8, z=13), v3(0.004, 1.716, -0.012)
    cloth = col("8d5238")
    g = join(0.035, ell(v3(-0.030, 0.052, -0.016), v3(0.200, 0.062, 0.190)), ell(v3(-0.135, 0.026, -0.010), v3(0.095, 0.050, 0.110)), ell(v3(0.0, 0.008, 0.0), v3(0.155, 0.046, 0.158)))
    v, q = clay(lambda p: np.maximum(g(p), -0.012 - p[:, 1]), v3(-0.26, -0.02, -0.22), v3(0.20, 0.15, 0.20), 0.0085, 620)
    who.add((v @ tip.T + up, q), lambda p, n: mix(weave(p, cloth, 0.10), cloth * 0.6, 0.6 * step(0.035, 0.012, np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 3.5)))), who.one("Head"), angle=65, name="cap")
    band_ = Loft([[-0.02, 0.157, 0.159], [0.03, 0.160, 0.162]])
    v, q = band_.belt(0.0, 0.034, 0.008, sides=26)
    who.add((v @ tip.T + up, q), lambda p, n: weave(p, cloth * 0.7, 0.08), who.one("Head"), angle=40, name="capband")
    at = up + tip @ v3(0.150, 0.010, 0.070)
    who.add(sweep(curve([at, at + v3(0.026, 0.060, -0.020), at + v3(0.042, 0.125, -0.070), at + v3(0.030, 0.165, -0.130)], 9), [0.004, 0.020, 0.024, 0.016, 0.001], [0.003, 0.004, 0.004, 0.003, 0.001], 6, out=(1, 0, 0.3)), lambda p, n: mix(tiled(col("5e8a72"), p), col("d8c27a"), 0.7 * step(at[1] + 0.10, at[1] + 0.14, p[:, 1])), who.one("Head"), angle=50, ao=0.5, name="feather")
    # tunic of good cloth, long ago
    body = torso(who, 1.10, 1.10)
    who.add(body.mesh(TRUNK, 28), lambda p, n: weave(p, purple, 0.12), who.trunk, name="shirt")

    def tail(p, n):
        out = mix(weave(p, purple, 0.12), deep, 0.5 * step(0.80, 0.58, p[:, 1]))
        a = np.arctan2(p[:, 0], p[:, 2]) * 0.22
        for s, y, k, w in ((0.12, 0.72, "9a7448", 0.036), (-0.13, 0.67, "4f7f86", 0.032), (0.42, 0.78, "a5564a", 0.034)):
            d = np.maximum(np.abs(a - s + (p[:, 1] - y) * 0.2), np.abs(p[:, 1] - y - (a - s) * 0.2))
            out = mix(out, weave(p, col(k), 0.06), (d < w).astype(float))
            out = mix(out, CREAM, 0.9 * ((np.abs(d - w + 0.006) < 0.0022) & (np.abs(np.sin((a + p[:, 1]) * 260)) > 0.4)))
        return mix(out, col(OLDGOLD), 0.75 * ((np.abs(p[:, 1] - 0.628) < 0.007) & (noise(p * 30) > 0.35)))                  # gold braid, half gone
    skirt(who, tail, 0.600, 1.10, 1.10, 1.36)
    low = Loft([[0.80, 0.226, 0.194, 0, 0.008], [0.90, 0.204, 0.176, 0, 0.008]] + [r.tolist() for r in body.rows if r[0] > 0.95], 2.3)
    vest(who, body, hide, 0.52, 0.840, 1.350, 0.012, edge=hide * 0.55, lower=low)
    for y, k in ((1.05, GOLD), (1.12, col("9aa6ad")), (1.19, col("b5604a"))):        # no two buttons alike
        q = body.at(0.62, y, 0.022)
        button(who, q, body.at(0.62, y, 0.05) - q, 0.0115, k)
    belt(who, body, tall=0.044)
    pouch(who, v3(-0.186, 0.900, 0.118), (0.092, 0.104, 0.050), -50, "7a4a2b", who.one("Hips"))
    for i, (x, h, k) in enumerate(((0.150, 0.0, "8fbf6a"), (0.186, -0.01, "c96f4a"))):   # little bottles on his belt
        q = v3(x, 0.905 + h, 0.140 - 0.045 * i)
        g = join(0.010, ell(q, v3(0.020, 0.026, 0.020)), lock([q, q + v3(0, 0.040, 0)], [0.010, 0.0085]))
        who.add(clay(g, q - 0.04, q + 0.06, 0.0065, 120), lambda p, n, k=k, q=q: mix(tiled(col(k), p), col("a87a4a"), (p[:, 1] > q[1] + 0.030).astype(float)), who.one("Hips"), form=g, angle=180, ao=0.5, name="bottle")
    long_sleeve(who, lambda p, n: weave(p, purple, 0.12), 1.0, cuff=col(OLDGOLD) * 0.92)
    faces.soft_hand(who, 1.12)
    scarf(who, mustard, 2, 0.032, 1.372, 0.094, ends=((0.45, 0.30),), stripe=col("8d5a35"))
    # what he carries on his back, and has for so long that it is part of him
    sack = col("8a7196")
    h = join(0.05, ell(v3(0, 1.235, -0.215), v3(0.178, 0.185, 0.140)), ell(v3(0.02, 1.36, -0.195), v3(0.125, 0.090, 0.110)))

    def bundle(p, n):
        out = weave(p, sack, 0.10)
        for (x, y), k, w in (((-0.07, 1.27), "4f7f86", 0.046), ((0.085, 1.17), "a5764a", 0.040)):
            d = np.maximum(np.abs(p[:, 0] - x + (p[:, 1] - y) * 0.25), np.abs(p[:, 1] - y - (p[:, 0] - x) * 0.25))
            back = p[:, 2] < -0.24
            out = mix(out, weave(p, col(k), 0.06), ((d < w) & back).astype(float))
            out = mix(out, CREAM, 0.9 * ((np.abs(d - w + 0.006) < 0.0024) & back & (np.abs(np.sin((p[:, 0] + p[:, 1]) * 260)) > 0.4)))
        return out
    who.add(clay(h, v3(-0.21, 1.02, -0.38), v3(0.21, 1.48, 0.0), 0.0100, 620), bundle, who.one("Chest"), form=h, angle=180, name="pack")
    for y, tilt in ((1.30, 0.05), (1.17, -0.03)):                                    # rope round it
        a = np.linspace(0, TAU, 25)
        rough = np.stack([np.sin(a) * 0.4, y + tilt * np.sin(a), np.cos(a) * 0.4 - 0.21], 1)
        mid = v3(0, y, -0.21)
        for _ in range(26):
            rough = rough - unit((rough - mid) * v3(1, 0, 1)) * np.maximum(h(rough), -0.01)[:, None] * 0.7
        who.add(sweep(rough, 0.0095, sides=6, out=Y), col("b58d55"), who.one("Chest"), name="rope")
    roll = v3(0, 1.475, -0.185)                                                      # a rolled blanket on top
    who.add(sweep([roll + v3(x, 0.01 * math.cos(x * 9), 0) for x in np.linspace(-0.185, 0.185, 7)], [0.040, 0.047, 0.047, 0.047, 0.040], sides=11, out=Y), lambda p, n: mix(weave(p, col("4f7f86"), 0.08), mustard, 0.85 * (np.abs(np.abs(p[:, 0]) - 0.115) < 0.014)), who.one("Chest"), name="blanket")
    pan = v3(-0.196, 1.17, -0.215)                                                   # and a pan that clinks
    who.add(sweep([pan, pan + v3(-0.012, 0, 0), pan + v3(-0.022, 0, 0)], [0.054, 0.056, 0.040], sides=14, out=Y), IRON * 0.75, who.one("Chest"), angle=35, name="pan")
    who.add(sweep([pan + v3(-0.010, 0.045, 0), pan + v3(-0.006, 0.15, 0.01)], [0.009, 0.011], sides=6), LEATHER, who.one("Chest"), name="handle")
    for x in (-1, 1):
        who.add(body.strap([[x * 0.95, 1.05], [x * 0.90, 1.16], [x * 1.05, 1.27], [x * 1.57, 1.335], [x * 2.2, 1.318]], 0.034, 0.010, 0.020, 14), lambda p, n: worn(p, LEATHER * 0.8), who.trunk, angle=45, name="strap")
    who.trousers("55483b", 0.082, low=0.315, top=0.82, puff=0.06)
    who.boots("5b3d28", 1.12, tall=0.35, shaft=0.074, cuff=0.045)
    return who


def arc_fold(p):
    """Laughter lines from the nose to the corners of the mouth."""
    x, y = np.abs(p[:, 0]), p[:, 1]
    d = np.abs(x - 0.036 - (1.556 - y) * 0.42)
    return step(0.0028, 0.0010, d) * step(1.522, 1.532, y) * step(1.560, 1.550, y) * (p[:, 2] > 0.05)


def fine_bodkin():
    """The same man, as he remembers himself: same colours, same mole, same brow that goes up."""
    who = Body("fine_bodkin", "d2a07a", big=1.04, down=0.036, shoulder=0.214)
    purple, deep, gold, wine, teal, hair = col("73509c"), col("46306a"), col("dcae50"), col("8e3a4c"), col("35665f"), "6d3f24"
    faces.face(who, "d6a57f", (0.134, 0.156, 0.140), (0.114, 0.110, 0.112), (1.530, 0.016), (0.0135, 0.0190, 0.0160), eye=(0.049, 1.600), half=(0.0138, 0.0186), nose_at=1.570, nose_out=0.0160, mouth=1.522, ears=True, k=0.065, chin=(1.440, 0.086, 0.034), brow=None, grin=(0.031, 0.0100, 0.0024), line="934a3c", blush=(0.078, 1.562, 0.023, 0.38), extra=lambda p, c: mole(p, brow_up(p, c, hair)))
    faces.soft_mouth(who, who.line)
    who.neck(0.060, soft=True)
    rows = [(1.42, 0.042, 1.315, 0.158, 0.020, 0.016), (2.00, 0.050, 1.300, 0.140, -0.100, 0.012), (2.75, 0.054, 1.285, 0.055, -0.150, 0.006)]
    top = faces.swept(who, 0.040, [(1.00, (0.60, 0.80), (1.22, 0.42), (1.50, -0.25), 1.35), (1.42, (1.28, 1.10), (1.85, 0.55), (2.2, -0.15), 1.55)], 0.042, k=1.06, flat=0.6, puff=0.085)
    falling(who, hair, rows, 1700, faces.parted(who, 0.040, 1.732, 0.136, low=1.36, square=2.6), top=top, low=1.24, tone=0.08, shell=1.10)
    body = torso(who, 0.94, 0.98)

    def coat(p, n):
        out = weave(p, purple, 0.05)
        w = 0.055 + 0.050 * step(1.05, 1.30, p[:, 1])
        d, f = np.abs(p[:, 0]) - w, p[:, 2] > 0
        out = mix(out, mix(weave(p, wine, 0.04), gold, 0.75 * row_of(p[:, 0], p[:, 1] % 0.05, 0.025, 0.026, 0.034, "star")), ((d < 0) & f).astype(float))
        return mix(out, gold, 0.95 * ((np.abs(d) < 0.0055) & f))
    who.add(body.mesh(TRUNK, 28), coat, who.trunk, name="coat")

    def tail(p, n):
        out = mix(weave(p, purple, 0.05), deep, 0.5 * step(0.85, 0.42, p[:, 1]))
        a = np.arctan2(p[:, 0], p[:, 2]) * 0.22
        out = mix(out, gold, 0.95 * ((np.abs(p[:, 1] - 0.462) < 0.009) | ((np.abs(np.abs(p[:, 0]) - 0.020 - 0.05 * step(0.95, 0.45, p[:, 1])) < 0.006) & (p[:, 2] > 0))))
        out = mix(out, gold, 0.8 * row_of(a, p[:, 1], 0.505, 0.034, 0.050, "flower"))
        return mix(out, deep * 0.45, 0.9 * ((np.abs(p[:, 0]) < 0.012 + 0.05 * step(0.95, 0.45, p[:, 1])) & (p[:, 2] > 0)))
    skirt(who, tail, 0.435, 0.94, 0.98, 1.44, 6)
    for y in (1.05, 1.11, 1.17):
        q = body.at(0.0, y, 0.002)
        button(who, q, Z, 0.0095)
    belt(who, body, tall=0.044, colour=col("3a2620"))
    # cravat, with the green stone
    g = join(0.008, *[ell(v3(0, 1.372 - i * 0.032, 0.090 + i * 0.016), v3(0.046 - i * 0.003, 0.025, 0.021)) for i in range(3)])
    who.add(clay(g, v3(-0.07, 1.26, 0.03), v3(0.07, 1.42, 0.17), 0.0070, 300), lambda p, n: weave(p, col("f0e8d6"), 0.02), who.trunk, form=g, angle=180, name="cravat")
    q = v3(0, 1.366, 0.116)
    who.add(clay(ell(q, v3(0.0135, 0.016, 0.009)), q - 0.03, q + 0.03, 0.006, 60), col("58b878"), who.trunk, ao=0, angle=20, name="gem")
    collar(who, deep, gap=0.40, r=0.092, y=1.340, tall=0.086, flare=0.020)
    # the cape, thrown back, gold inside
    cape = Loft([[0.16, 0.360, 0.320, 0, -0.030], [0.45, 0.315, 0.272, 0, -0.024], [0.80, 0.268, 0.220, 0, -0.018], [1.10, 0.240, 0.178, 0, -0.012], [1.26, 0.222, 0.146, 0, -0.008], [1.335, 0.158, 0.112, 0, -0.008]], 2.3, fold=lambda a, y: 1 + 0.050 * np.sin(a * 8 + 0.4) * step(1.15, 0.4, y))
    wide = lambda t: 1.50 + 0.10 * step(0.4, 0.75, t) - 0.35 * step(0.8, 1.0, t)
    who.add(cape.panel(wide, lambda t: TAU - wide(t), lambda u: 0.17 + 0.02 * np.cos(u * 30), 1.335, 0.0, 0.007, 29, 7), lambda p, n: np.where(((np.einsum("ij,ij->i", n, unit((p - v3(0, 0, -0.03)) * v3(1, 0, 1))) < 0))[:, None], weave(p, gold * 0.85, 0.05), mix(weave(p, teal, 0.05), gold, 0.9 * (np.abs(p[:, 1] - 0.225) < 0.010)[:, None][:, 0])), who.dress, angle=60, ao=0.35, name="cape")
    for x in (-1, 1):
        q = body.at(x * 0.95, 1.325, 0.016)
        button(who, q, body.at(x * 0.95, 1.325, 0.05) - q, 0.021)
    a = np.linspace(-0.92, 0.92, 9)
    who.add(sweep(np.array([body.at(k, 1.322 - 0.045 * math.cos(k * 1.6), 0.016) for k in a]), 0.0052, sides=6, out=Y), gold, who.trunk, ao=0.6, name="chain")
    long_sleeve(who, lambda p, n: weave(p, purple, 0.05), 0.98, cuff=gold * 0.95, puff=0.025)
    faces.soft_hand(who, 1.06)
    who.trousers("3a3444", 0.078, low=0.365, top=0.82)
    who.boots("3b2a26", 1.06, tall=0.40, shaft=0.072, cuff=0.050)
    return who


def brow_up(p, c, hair):
    k = col(hair)
    for x, up in ((-1, 0.0), (1, 0.008)):
        c = mix(c, k, 0.92 * faces.arc(p, 0.051, 1.638 + up, 0.022, 0.0050, 0.0048, 0.0010, 0.5) * (p[:, 0] * x > 0))
    return c


TOWN = {"traveller": traveller, "old_man": old_man, "shawl_lady": shawl_lady, "boy": boy, "cap_man": cap_man, "old_lady": old_lady, "vest_man": vest_man, "blonde_lady": blonde_lady, "scarf_lady": scarf_lady, "girl": girl, "headscarf_lady": headscarf_lady, "bodkin": bodkin, "fine_bodkin": fine_bodkin}
