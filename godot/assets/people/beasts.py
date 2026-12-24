"""Bodkin's cat, the gargoyles and the dragon. Their bones are the joints their
scripts have always moved (slice/cat.gd, gargoyle.gd, dragon.gd)."""
import faces
from body import *  # noqa: F403


class Beast(Person):
    """Modelled at a handy size and brought to its own at the end."""

    def __init__(self, name, bones, size, reach=0.22, ground=True):
        super().__init__(name, bones)
        self.size, self.reach, self.ground, self.near = size, reach * size, ground, 0.02

    def settled(self, p):
        return np.asarray(p, float) * self.size

    def one(self, bone):
        return lambda p: {bone: 1.0}


# ---------- Button ----------

def cat():
    K = 4.0
    q = lambda *a: v3(*a) * K
    away = 0.5                                            # her tail is made beside her, straight, and put on in the game
    tail = [(f"T{n}", "Body" if n == 0 else f"T{n - 1}", q(away, 0.028, -0.115 + n * 0.055)) for n in range(7)]
    who = Beast("cat", [("Body", None, q(0, 0, 0)), ("Paw", None, q(-0.031, 0.205, 0.050)), ("Head", None, q(0, 0.315, 0.052)), ("EarL", "Head", q(0.034, 0.349, 0.048)), ("EarR", "Head", q(-0.034, 0.349, 0.048)), ("LidL", "Head", q(0.0255, 0.323, 0.0935)), ("LidR", "Head", q(-0.0255, 0.323, 0.0935))] + tail, 1 / K)
    fur, dark, white, pink = col("a5a4a6"), col("5a5860"), col("f3ede2"), col("dc9f98")
    side = lambda b: lambda p: {b + ("L" if p[0] > 0 else "R"): 1.0}

    # ---- the body: a pear, sat down
    body = join(0.10, lock(curve([q(0, 0.070, -0.052), q(0, 0.135, -0.044), q(0, 0.205, -0.006), q(0, 0.262, 0.024), q(0, 0.300, 0.036)], 9), np.array([0.094, 0.090, 0.073, 0.056, 0.048]) * K),
                *[ell(q(x * 0.062, 0.060, -0.006), q(0.043, 0.060, 0.080)) for x in (-1, 1)])
    feet = [ell(q(x * 0.074, 0.018, 0.066), q(0.028, 0.020, 0.044)) for x in (-1, 1)]
    whole = join(0.05, body, *feet)

    def bars(s, wide=0.0):
        return step(0.10 + wide, 0.55 + wide, np.sin(s))

    def coat(p, n):
        y, a = p[:, 1] / K, np.arctan2(p[:, 0], p[:, 2] + 0.05 * K)
        out = mix(tiled(fur, p), dark, 0.82 * bars(y * 118 + 1.6 * np.cos(a * 2) + 2.2, 0.1) * step(0.55, 1.15, np.abs(a)))
        out = mix(out, dark, 0.70 * step(0.35, 0.12, np.abs(np.abs(a) - math.pi)) * step(0.05, 0.10, y))
        bib = step(0.95, 0.55, np.abs(a)) * step(0.0, 0.3, n[:, 2] + 0.25)
        out = mix(out, white, bib)
        return mix(out, white, step(0.040, 0.030, y) * step(0.020, 0.040, p[:, 2] / K))
    who.add(clay(whole, q(-0.13, -0.005, -0.17), q(0.13, 0.33, 0.13), 0.030, 1500), coat, who.one("Body"), form=whole, angle=180, clean=True, ao=0.35, name="body")

    # ---- front legs, with round mittens
    def leg(x, hold, name):
        f = join(0.05, lock(curve([q(x * 0.031, 0.222, 0.036), q(x * 0.032, 0.160, 0.066), q(x * 0.033, 0.090, 0.082), q(x * 0.034, 0.030, 0.086)], 7), np.array([0.026, 0.027, 0.0215, 0.0220]) * K), ell(q(x * 0.035, 0.020, 0.098), q(0.0275, 0.0205, 0.0345)))
        toe = lambda p: step(0.0035, 0.0012, np.abs(np.abs(p[:, 0] / K - x * 0.035) - 0.0085)) * step(0.112, 0.122, p[:, 2] / K) * step(0.030, 0.022, p[:, 1] / K)
        paint = lambda p, n: mix(mix(mix(tiled(fur, p), dark, 0.75 * bars(p[:, 1] / K * 150 + 1.0, 0.1)), white, step(0.115, 0.085, p[:, 1] / K)), dark, 0.55 * toe(p))
        who.add(clay(f, q(x * 0.031 - 0.045, -0.004, 0.0), q(x * 0.031 + 0.045, 0.255, 0.145), 0.024, 560), paint, hold, form=f, angle=180, clean=True, ao=0.35, name=name)
    leg(1, who.one("Body"), "leg")
    leg(-1, who.one("Paw"), "paw")

    # ---- her head: a soft wide cushion with cheeks
    c = q(0, 0.330, 0.056)
    skull = join(0.10, ell(c, q(0.075, 0.062, 0.062)), *[ell(c + q(x * 0.036, -0.022, 0.012), q(0.043, 0.034, 0.046)) for x in (-1, 1)], ell(c + q(0, -0.020, 0.040), q(0.030, 0.021, 0.028)))
    nose = join(0.02, skull, *[ell(c + q(x * 0.0125, -0.0235, 0.0525), q(0.0165, 0.0125, 0.0135)) for x in (-1, 1)])
    eye, half = (0.0305, 0.3340), (0.0172, 0.0190)

    def look(p, n):
        x, y, z = (p / K).T
        ax = np.abs(x)
        out = tiled(fur, p)
        crown = step(0.350, 0.362, y) * step(0.045, 0.030, ax)
        out = mix(out, dark, 0.85 * crown * step(0.0, 0.5, np.cos(x * 300)))
        out = mix(out, dark, 0.80 * step(0.036, 0.050, ax) * bars(y * 230 + ax * 90 + 1.5, 0.25) * step(0.092, 0.060, z))
        muzzle = step(1.12, 0.96, np.hypot(ax / 0.034, (y - 0.303) / 0.022)) + step(0.0085, 0.0050, ax - 0.10 * (0.350 - y)) * step(0.358, 0.345, y)
        out = mix(out, white, np.clip(muzzle, 0, 1) * step(0.05, 0.08, z))
        out = mix(out, white, step(0.300, 0.288, y) * step(0.04, 0.08, z))
        front = z > 0.08
        r = np.hypot((ax - eye[0]) / half[0], (y - eye[1]) / half[1])
        out = mix(out, col("4a3f42"), front * step(1.06, 1.00, r))
        out = mix(out, mix(tiled(col("a6da62"), p), col("e2f5a0"), step(eye[1] + 0.004, eye[1] - 0.012, y)), front * step(0.99, 0.93, r))
        r2 = np.hypot((ax - eye[0] + 0.0010) / 0.0094, (y - eye[1]) / 0.0140)
        out = mix(out, col("231c1e"), front * step(1.05, 0.92, r2))
        out = mix(out, v3(1, 1, 1), front * step(0.0046, 0.0034, np.hypot(x - np.sign(x) * eye[0] - 0.0040, y - eye[1] - 0.0068)))
        w = 0.0105                                         # the mouth: a small w
        curve_ = np.abs(y - 0.3000 + 0.0040 * np.sqrt(np.clip(1 - ((ax - w * 0.55) / (w * 0.55)) ** 2, 0, 1)))
        out = mix(out, col("6a4a48"), 0.9 * front * step(0.0016, 0.0008, curve_) * (ax < w * 1.1))
        out = mix(out, col("6a4a48"), 0.9 * front * step(0.0013, 0.0007, ax) * (np.abs(y - 0.3025) < 0.0035))
        return mix(out, pink, 0.22 * front * bell(np.hypot(ax - 0.047, y - 0.313), 0.010))
    who.add(clay(nose, q(-0.095, 0.255, -0.02), q(0.095, 0.41, 0.14), 0.024, 1500), look, who.one("Head"), form=nose, angle=180, clean=True, fine=1.7, name="head")
    tip = c + q(0, -0.0115, 0.0665)
    g = join(0.01, ell(tip, q(0.0085, 0.0055, 0.0060)), ell(tip + q(0, -0.0035, 0), q(0.0040, 0.0045, 0.0050)))
    who.add(clay(g, tip - 0.06, tip + 0.06, 0.010, 90), pink, who.one("Head"), form=g, angle=180, clean=True, ao=0.2, name="nose")
    for x in (-1, 1):                                     # lids: the same cheek, a hair proud of it
        hold = side("Lid")
        e = np.linspace(0, 1, 6)
        a = np.arange(16) * TAU / 16
        pts = [[x * eye[0] * K, eye[1] * K]] + [[(x * eye[0] + half[0] * 1.16 * r * math.sin(b)) * K, (eye[1] + half[1] * 1.14 * r * math.cos(b)) * K] for r in (0.5, 1.0) for b in a]
        z = np.full(len(pts), 0.14 * K)
        flat = np.array(pts)
        for _ in range(60):
            z -= np.clip(nose(np.column_stack([flat, z])), -0.02, 0.05) * 0.8
        v = np.column_stack([flat, z + 0.0014 * K])
        f = [[0, 1 + i, 1 + (i + 1) % 16] for i in range(16)] + [[1 + i, 17 + i, 17 + (i + 1) % 16, 1 + (i + 1) % 16] for i in range(16)]
        if np.cross(v[f[0][1]] - v[0], v[f[0][2]] - v[0])[2] < 0:
            f = [t[::-1] for t in f]
        who.add((v, f), lambda p, n: mix(tiled(fur, p), dark, 0.8 * step(0.0016, 0.0008, np.abs(p[:, 1] / K - eye[1] + 0.006 + 0.004 * np.cos((np.abs(p[:, 0]) / K - eye[0]) * 110)))), hold, form=nose, angle=180, clean=True, ao=0, name="lid")
        ear = cut(0.02, join(0.02, lock(curve([c + q(x * 0.040, 0.030, -0.006), c + q(x * 0.050, 0.062, -0.006), c + q(x * 0.057, 0.092, -0.008)], 6), np.array([0.034, 0.024, 0.0065]) * K, 0.42, [[0, 0, 1.0]] * 6)), ell(c + q(x * 0.049, 0.052, 0.013), q(0.0165, 0.034, 0.012)))
        inside = lambda p, n: mix(tiled(fur * 0.92, p), pink, step(0.001, -0.004, ell(c + q(np.sign(p[0, 0]) * 0.049, 0.050, 0.010), q(0.019, 0.036, 0.016))(p)))
        who.add(clay(ear, c + q(x * 0.048 - 0.045, 0.0, -0.035), c + q(x * 0.048 + 0.045, 0.108, 0.035), 0.020, 260), inside, side("Ear"), form=ear, angle=180, clean=True, name="ear")
        for i in range(3):
            who.add(sweep(curve([c + q(x * 0.026, -0.022 - i * 0.004, 0.058), c + q(x * 0.062, -0.016 - i * 0.009, 0.062), c + q(x * 0.094, -0.016 - i * 0.016, 0.050)], 4), np.array([0.0009, 0.0008, 0.0003]) * K, sides=3), white, who.one("Head"), ao=0, name="whisker")
    # ---- a red collar and the bell that gives her away
    a = np.linspace(0, TAU, 21)
    ring = np.stack([np.sin(a) * 0.0580, 0.283 - np.cos(a) * 0.010, 0.036 + np.cos(a) * 0.0600], 1) * K
    who.add(sweep(ring, 0.0085 * K, 0.0060 * K, 7, out=Y), col("bb4038"), who.one("Body"), name="collar")
    b = q(0, 0.258, 0.100)
    bell_ = ell(b, q(0.0145, 0.0145, 0.0145))
    who.add(clay(bell_, b - 0.08, b + 0.08, 0.016, 130), lambda p, n: mix(tiled(col("e2b04c"), p), col("5f4220"), ((np.abs(p[:, 1] - b[1] + 0.012) < 0.006) | ((np.abs(p[:, 0]) < 0.006) & (p[:, 1] < b[1] - 0.012))) & (p[:, 2] > b[2])), who.one("Body"), form=bell_, angle=180, ao=0.4, clean=True, name="bell")
    # ---- the tail
    z0 = -0.115
    path = np.array([q(away, 0.028, z0 + s) for s in np.linspace(-0.014, 0.400, 22)])
    k = np.linspace(0, 1, 22)
    thick = (0.0215 + 0.0065 * np.sin(k * math.pi) + 0.004 * k) * np.sqrt(np.clip(1 - np.clip((k - 0.72) / 0.28, 0, 1) ** 2.4, 0.02, 1)) * K

    def on_tail(p):
        s = (p[2] / K - z0) / 0.055
        n = int(np.clip(math.floor(s), 0, 6))
        f = s - n
        if f < 0.28 and n > 0:
            w = 0.5 + 0.5 * f / 0.28
            return {f"T{n}": w, f"T{n - 1}": 1 - w}
        if f > 0.72 and n < 6:
            w = 0.5 * (f - 0.72) / 0.28
            return {f"T{n}": 1 - w, f"T{n + 1}": w}
        return {f"T{n}": 1.0}
    who.add(sweep(path, thick, sides=12, out=Y), lambda p, n: mix(mix(tiled(fur, p), dark, 0.85 * bars((p[:, 2] / K - z0) * 118 - 0.8)), dark, step(0.335, 0.350, p[:, 2] / K - z0)), on_tail, angle=180, clean=True, ao=0.15, name="tail")
    return who


# ---------- the gargoyle ----------

def gargoyle():
    bones = [("Body", None, v3(0, 0, 0)), ("Head", "Body", v3(0, 0.17, 0.56)), ("Tail", "Body", v3(0, 0, -0.46))]
    for s, x in (("L", 1), ("R", -1)):
        bones += [("Inner" + s, "Body", v3(x * 0.13, 0.20, 0.24)), ("Outer" + s, "Inner" + s, v3(x * 1.13, 0.20, 0.36)), ("Arm" + s, "Body", v3(x * 0.20, -0.02, 0.32)), ("Leg" + s, "Body", v3(x * 0.15, -0.06, -0.34))]
    who = Beast("gargoyle", bones, 1.0, 0.30, ground=False)
    stone, deep, pale, hide, bone = col("9296a3"), col("585b6c"), col("b9bcc4"), col("8a5066"), col("e4d8bc")
    of = lambda b: lambda p: {b + ("L" if p[0] > 0 else "R"): 1.0}

    def carved(p, n):
        """Cut with a broad chisel: flat strokes, worn pale on top."""
        s = noise(p * 9) * 0.6 + noise(p * 26 + 3) * 0.4
        out = mix(tiled(stone, p), deep, 0.55 * step(0.45, 0.75, s))
        stroke = np.sin((p[:, 1] * 0.8 + p[:, 2] * 0.5 + np.abs(p[:, 0]) * 0.4) * 130 + noise(p * 7) * 9)
        out = out * (1 + 0.045 * stroke)[:, None]
        out = mix(out, pale, 0.55 * step(0.45, 1.0, n[:, 1]))
        return mix(out, col("71805c"), 0.45 * step(0.60, 0.78, noise(p * 6 + 11)) * step(0.1, 0.7, n[:, 1]))        # old lichen
    chip = dict(angle=9, ao=0.45)

    f = join(0.08, lock(curve([[0, 0.0, -0.46], [0, 0.02, -0.30], [0, 0.04, -0.10], [0, 0.07, 0.10], [0, 0.10, 0.28], [0, 0.14, 0.42], [0, 0.17, 0.54]], 12), [0.13, 0.180, 0.165, 0.215, 0.270, 0.225, 0.150]),
             *[ell(v3(x * 0.115, -0.050, 0.28), v3(0.130, 0.100, 0.135)) for x in (-1, 1)], *[ell(v3(x * 0.215, 0.085, 0.31), v3(0.130, 0.145, 0.140)) for x in (-1, 1)], *[ell(v3(x * 0.150, -0.015, -0.33), v3(0.115, 0.135, 0.150)) for x in (-1, 1)])
    who.add(clay(f, v3(-0.38, -0.25, -0.66), v3(0.38, 0.42, 0.74), 0.026, 900), carved, who.one("Body"), name="body", **chip)
    for i in range(7):                                    # broad plates down the back
        z = 0.42 - i * 0.135
        y = [0.335, 0.335, 0.275, 0.225, 0.195, 0.185, 0.130][i]
        t = 0.085 + 0.055 * math.sin(math.pi * (i + 0.6) / 7)
        g = lock([[0, y - 0.05, z + 0.02], [0, y + t * 0.45, z - 0.035], [0, y + t, z - 0.105]], [0.066, 0.050, 0.008], 0.42, [[1.0, 0, 0]] * 3)
        who.add(clay(g, v3(-0.08, y - 0.13, z - 0.17), v3(0.08, y + t + 0.05, z + 0.12), 0.016, 70), lambda p, n: mix(carved(p, n), deep * 0.8, 0.5), who.one("Body"), name="plate", **chip)

    # ---- the head: heavy brow, underbite, great bat ears; a bully more than a beast
    h = v3(0, 0.17, 0.56)
    f = join(0.045, ell(h + v3(0, 0.055, 0.075), v3(0.165, 0.145, 0.155)), ell(h + v3(0, 0.005, 0.200), v3(0.120, 0.075, 0.115)), ell(h + v3(0, -0.075, 0.170), v3(0.135, 0.062, 0.140)), *[ell(h + v3(x * 0.062, 0.110, 0.205), v3(0.078, 0.036, 0.050), turned(z=x * 16)) for x in (-1, 1)], ell(h + v3(0, 0.040, 0.300), v3(0.045, 0.034, 0.035)))
    f = cut(0.02, f, *[ell(h + v3(x * 0.070, 0.066, 0.238), v3(0.036, 0.022, 0.030)) for x in (-1, 1)], ell(h + v3(0, -0.028, 0.310), v3(0.110, 0.0085, 0.110)))
    eyes = lambda p: np.min([np.linalg.norm((p - h - v3(x * 0.070, 0.066, 0.222)) / v3(1, 0.7, 1), axis=1) for x in (-1, 1)], axis=0)
    who.add(clay(f, h + v3(-0.22, -0.17, -0.12), h + v3(0.22, 0.24, 0.38), 0.0165, 1150), lambda p, n: mix(mix(carved(p, n), deep * 0.55, step(0.050, 0.030, eyes(p))), col("3a2430"), step(0.013, 0.006, np.abs(p[:, 1] - h[1] + 0.028)) * step(0.17, 0.20, p[:, 2] - h[2])), who.one("Head"), fine=1.5, name="head", **chip)
    for x in (-1, 1):
        g = lock(curve([h + v3(x * 0.090, 0.140, 0.080), h + v3(x * 0.165, 0.225, 0.040), h + v3(x * 0.195, 0.315, -0.045), h + v3(x * 0.150, 0.365, -0.150)], 8), [0.054, 0.046, 0.032, 0.006])
        who.add(clay(g, h + v3(x * 0.15 - 0.12, 0.06, -0.20), h + v3(x * 0.15 + 0.12, 0.42, 0.16), 0.0160, 210), lambda p, n: mix(tiled(col("5a5460"), p), col("37333e"), step(0.2, 0.6, np.sin(p[:, 1] * 150 - p[:, 2] * 90))), who.one("Head"), angle=40, name="horn")
        g = cut(0.012, lock([h + v3(x * 0.115, 0.050, 0.050), h + v3(x * 0.225, 0.105, 0.010), h + v3(x * 0.335, 0.175, -0.050)], [0.050, 0.058, 0.007], 0.40, [[0, -0.5, 1.0]] * 3), ell(h + v3(x * 0.215, 0.085, 0.045), v3(0.075, 0.036, 0.028), turned(z=x * 28)))
        who.add(clay(g, h + v3(x * 0.22 - 0.15, -0.02, -0.10), h + v3(x * 0.22 + 0.15, 0.23, 0.13), 0.0150, 170), lambda p, n: mix(carved(p, n), hide, 0.75 * step(0.1, 0.5, n[:, 2]) * step(0.13, 0.17, np.abs(p[:, 0]))), who.one("Head"), name="ear", **chip)
        for tx, tz, long, r in ((0.072, 0.262, 0.082, 0.020), (0.030, 0.290, 0.036, 0.014)):      # tusks, up from below
            at = h + v3(x * tx, -0.045, tz)
            who.add(sweep([at, at + v3(x * 0.006, long * 0.55, 0.012), at + v3(x * 0.002, long, 0.004)], [r, r * 0.8, 0.002], sides=7), bone, who.one("Head"), angle=60, ao=0.5, name="tusk")

    # ---- limbs: thick forearms, big blunt hands
    for x in (-1, 1):
        a = v3(x * 0.20, -0.02, 0.32)
        g = join(0.035, lock(curve([a + v3(0, 0.05, 0), a + v3(x * 0.012, -0.10, -0.035), a + v3(x * 0.015, -0.22, -0.045), a + v3(x * 0.010, -0.34, 0.020), a + v3(0, -0.43, 0.070)], 9), [0.105, 0.098, 0.072, 0.096, 0.066]), ell(a + v3(0, -0.455, 0.100), v3(0.078, 0.052, 0.075)), *[lock([a + v3(d * 0.052, -0.455, 0.130), a + v3(d * 0.066, -0.470, 0.195)], [0.032, 0.026]) for d in (-1, 0, 1)])
        who.add(clay(g, a + v3(-0.16, -0.54, -0.16), a + v3(0.16, 0.18, 0.26), 0.0200, 560), carved, of("Arm"), name="arm", **chip)
        b = v3(x * 0.15, -0.06, -0.34)
        g2 = join(0.035, lock(curve([b + v3(0, 0.03, 0), b + v3(x * 0.02, -0.10, 0.065), b + v3(x * 0.02, -0.24, 0.050), b + v3(x * 0.01, -0.35, -0.050), b + v3(0, -0.44, -0.020)], 9), [0.125, 0.122, 0.082, 0.062, 0.058]), ell(b + v3(0, -0.458, 0.015), v3(0.076, 0.046, 0.082)), *[lock([b + v3(d * 0.050, -0.462, 0.045), b + v3(d * 0.064, -0.472, 0.112)], [0.030, 0.024]) for d in (-1, 0, 1)])
        who.add(clay(g2, b + v3(-0.17, -0.53, -0.16), b + v3(0.17, 0.18, 0.24), 0.0200, 560), carved, of("Leg"), name="leg", **chip)
        for spot, bn in ((a + v3(0, -0.470, 0.200), "Arm"), (b + v3(0, -0.472, 0.116), "Leg")):
            for d in (-1, 0, 1):
                s = spot + v3(d * 0.066, 0, 0)
                who.add(sweep([s, s + v3(0, -0.012, 0.040), s + v3(0, -0.060, 0.060)], [0.021, 0.016, 0.002], sides=6), col("3a3742"), of(bn), angle=50, name="claw")

    # ---- tail with a stone spade
    g = join(0.03, lock(curve([[0, 0, -0.36], [0, -0.02, -0.62], [0, -0.02, -0.86], [0, 0.05, -1.10], [0, 0.13, -1.27]], 9), [0.115, 0.080, 0.058, 0.044, 0.036]), lock([[0, 0.12, -1.25], [0, 0.165, -1.36], [0, 0.225, -1.52]], [0.050, 0.100, 0.006], 0.34, [[0, 1.0, 0.45]] * 3))
    who.add(clay(g, v3(-0.17, -0.16, -1.60), v3(0.17, 0.30, -0.22), 0.0200, 420), carved, who.one("Tail"), name="tail", **chip)

    # ---- wings: an arm, three fingers, and hide drawn tight between them
    def on_wing(p):
        s = "L" if p[0] > 0 else "R"
        w = float(step(1.03, 1.23, abs(p[0])))
        return {"Outer" + s: w, "Inner" + s: 1 - w}

    def leather(p, n):
        x = np.abs(p[:, 0]) - 0.13
        out = mix(tiled(hide, p), hide * 0.52, 0.6 * step(0.35, 0.8, noise(p * v3(7, 7, 3))))
        vein = np.abs(np.sin(np.arctan2(p[:, 2] - 0.4, x - 0.8) * 9 + noise(p * 5) * 2.0))
        out = mix(out, hide * 1.35, 0.35 * step(0.14, 0.03, vein))
        return mix(out, hide * 0.45, 0.6 * step(-0.44, -0.62, p[:, 2]))
    for x in (1, -1):
        root, wrist = v3(x * 0.13, 0.20, 0.24), v3(x * 1.13, 0.20, 0.36)
        nu, nv = 25, 7
        sheet = np.zeros((nv, nu, 3))
        for i in range(nu):
            u = i / (nu - 1) * 2.35
            if u <= 1:
                front = 0.24 + 0.12 * u
                back = -0.42 - 0.12 * u + 0.17 * abs(math.sin(math.pi * u))
            else:
                w = (u - 1) / 1.35
                front = 0.36 + 0.06 * math.sin(math.pi * w) - 0.62 * w * w
                back = -0.50 + 0.20 * abs(math.sin(math.pi * w * 3)) + 0.10 * w
            back = min(back, front - 0.004)
            for j in range(nv):
                v = j / (nv - 1)
                sag = -0.07 * math.sin(math.pi * v) * (abs(math.sin(math.pi * (u if u <= 1 else (u - 1) / 1.35 * 3))) * 0.8 + 0.2)
                sheet[j, i] = [x * (0.13 + u), 0.20 + sag, back + (front - back) * v]
        up = sheet + v3(0, 0.008, 0)
        v, q = slab(up, sheet - v3(0, 0.008, 0))
        who.add((v, fix(v, q)), leather, on_wing, angle=60, name="wing")
        g = join(0.02, lock(curve([root - v3(x * 0.03, 0, 0), root + v3(x * 0.42, 0.045, 0.06), root + v3(x * 0.72, 0.030, 0.10), wrist], 9), [0.088, 0.072, 0.056, 0.060]), lock([wrist + v3(0, 0.02, 0.02), wrist + v3(x * 0.01, 0.055, 0.10), wrist + v3(-x * 0.02, 0.040, 0.19)], [0.040, 0.028, 0.005]))
        lo, hi = np.minimum(root, wrist) - 0.13, np.maximum(root, wrist) + 0.13
        who.add(clay(g, lo, hi + v3(0, 0, 0.12), 0.0220, 380), carved, on_wing, name="wingarm", **chip)
        for e in (1 / 3, 2 / 3, 1.0):
            end = v3(x * (1.13 + 1.35 * e), 0.20, -0.47 + 0.10 * e + (0.05 if e < 1 else 0.10))
            if e == 1.0:
                end = v3(x * 2.48, 0.20, -0.28)
            mid = wrist + (end - wrist) * 0.5 + v3(0, 0.045, 0.10 * (e == 1.0))
            who.add(sweep(curve([wrist, mid, end], 7), [0.046, 0.034, 0.024, 0.006], sides=7), carved, on_wing, angle=40, name="finger")
    return who


# ---------- the dragon ----------

def dragon():
    D = 0.15
    q = lambda *a: v3(*a) * D
    TAIL, NECK, HEAD = 8, 5, 4.1
    bones = [("Hips", None, q(0, 0, -0.2)), ("Chest", "Hips", q(0, 0, -0.1))]
    bones += [(f"T{n}", "Hips" if n == 0 else f"T{n - 1}", q(0, 0, -1.4 - n * 0.85)) for n in range(TAIL)]
    bones += [(f"N{n}", "Chest" if n == 0 else f"N{n - 1}", q(0, 0, 1.4 + n * 0.54)) for n in range(NECK)]
    bones += [("Head", f"N{NECK - 1}", q(0, 0, HEAD)), ("Jaw", "Head", q(0, -0.10, HEAD + 0.05))]
    for s, x in (("L", 1), ("R", -1)):
        bones += [("W1" + s, "Chest", q(x * 0.5, 0.42, 0.95)), ("W2" + s, "W1" + s, q(x * 2.1, 0.42, 0.70)), ("W3" + s, "W2" + s, q(x * 3.7, 0.42, 1.35)),
                  ("A1" + s, "Chest", q(x * 0.52, -0.25, 0.95)), ("A2" + s, "A1" + s, q(x * 0.66, -0.95, 0.75)), ("L1" + s, "Hips", q(x * 0.46, -0.15, -1.05)), ("L2" + s, "L1" + s, q(x * 0.66, -0.98, -0.75))]
    who = Beast("dragon", bones, 1 / D, 0.16, ground=False)
    who.picture, who.over = 2048, 1
    back, flank, belly, horn, dark, skin = col("6d2430"), col("a83a38"), col("dcae72"), col("d9c6a0"), col("33222b"), col("c2553a")

    order = [(f"T{n}", -1.4 - n * 0.85 - 0.42) for n in range(TAIL - 1, -1, -1)] + [("Hips", -0.75), ("Chest", 0.60)] + [(f"N{n}", 1.67 + n * 0.54) for n in range(NECK)] + [("Head", HEAD + 0.10)]

    def along(p):
        z = p[2] / D
        if z <= order[0][1]:
            return {order[0][0]: 1.0}
        for (a, za), (b, zb) in zip(order, order[1:]):
            if z < zb:
                w = (z - za) / (zb - za)
                return {a: 1 - w, b: w}
        return {"Head": 1.0}

    marks = np.array([[-8.6, 0.05], [-7.2, 0.085], [-5.4, 0.17], [-3.6, 0.30], [-2.2, 0.47], [-1.2, 0.64], [-0.3, 0.62], [0.6, 0.80], [1.2, 0.72], [1.8, 0.50], [2.6, 0.37], [3.4, 0.315], [4.1, 0.31]])
    zs = np.linspace(-8.3, 4.15, 40)
    fat = np.interp(zs, marks[:, 0], marks[:, 1])

    def scales(p, n, base=None, size=0.26):
        """Broad overlapping scales, drawn: a lit face and a dark lower edge."""
        z, a = p[:, 2] / D, np.arctan2(p[:, 0], p[:, 1] - 0.0)
        r = np.interp(z, marks[:, 0], marks[:, 1])
        around = np.maximum(np.round(TAU * r / size / 2) * 2, 6)
        row = z / (size * 0.72)
        out = np.zeros(len(p)) + 0.5
        k = np.floor(row)
        for o in (0, 1):                                   # each row lies over the one behind it
            j = k + o
            s = np.modf(np.abs(a / TAU * around + 0.5 * (j % 2) + 100))[0] - 0.5
            t = row - j
            inside = np.hypot(s * 1.85, t * 1.0 + 0.0) < 0.98
            shade = 0.62 + 0.50 * np.clip(-t * (1 if o else -1), 0, 1)
            edge = np.hypot(s * 1.85, t) > 0.80
            out = np.where(inside & (t <= 0), np.where(edge, 0.55, 0.85 + 0.35 * np.clip(-t, 0, 1)), out) if o else np.where(inside & (t > 0), np.where(edge, 0.55, 1.02 - 0.18 * t), out)
        return out

    def hide(p, n):
        y = n[:, 1]
        z, x = p[:, 2] / D, np.abs(p[:, 0]) / D
        c = mix(tiled(flank, p), back, step(-0.15, 0.80, y))
        c = c * scales(p, n)[:, None]
        r = np.interp(z, marks[:, 0], marks[:, 1])
        low = step(0.03, -0.03, x - 0.66 * r) * (p[:, 1] < 0) * (y < 0.1)
        plate = np.modf(np.abs(z / 0.30 + 0.9 * (x / np.maximum(r, 0.1)) ** 2 * 0.25 + 50))[0]
        under = tiled(belly, p) * (0.70 + 0.36 * step(0.0, 0.30, plate) * step(1.0, 0.88, plate))[:, None]
        return mix(c, under, low)
    f = join(0.07, lock(np.column_stack([zs * 0, zs * 0, zs]) * D, fat * D), *[ell(q(x * 0.46, 0.16, 0.85), q(0.42, 0.50, 0.62)) for x in (-1, 1)], *[ell(q(x * 0.42, -0.04, -0.98), q(0.36, 0.52, 0.62)) for x in (-1, 1)])
    who.add(clay(f, q(-1.05, -0.95, -8.6), q(1.05, 0.95, 4.6), 0.0175, 2600), hide, along, form=f, angle=180, clean=True, fine=0.95, name="trunk")
    for i in range(19):                                    # a crest of broad blades, tallest at the shoulders
        z = 3.70 - i * 0.60
        r = float(np.interp(z, marks[:, 0], marks[:, 1]))
        t = (0.24 + 0.34 * math.exp(-((z - 0.9) / 1.9) ** 2) + 0.10 * math.exp(-((z - 3.4) / 0.8) ** 2)) * float(step(-8.6, -5.2, z)) + 0.05
        g = [q(0, r * 0.82, z + 0.16), q(0, r + t * 0.55, z - 0.02), q(0, r + t, z - 0.36)]
        w = np.array([0.18, 0.17, 0.012]) * (0.45 + t) * D
        who.add(sweep(curve(g, 5), w * 0.40, w, sides=8, out=Z), lambda p, n, r=r, t=t: mix(tiled(dark, p), horn * 0.95, 0.75 * step(r + t * 0.1, r + t, p[:, 1] / D)), along, angle=60, name="crest")
    g = lock([q(0, 0, -8.0), q(0, 0, -8.55), q(0, 0, -9.25)], np.array([0.12, 0.42, 0.02]) * D, 0.30, [[0, 1.0, 0]] * 3)
    who.add(clay(g, q(-0.55, -0.25, -9.4), q(0.55, 0.25, -7.8), 0.0140, 200), lambda p, n: mix(tiled(dark, p), horn * 0.8, 0.55 * step(-8.6, -9.3, p[:, 2] / D)), along, form=g, angle=180, clean=True, name="spade")

    # ---- the head
    h = v3(0, 0, HEAD)
    s = lambda *a: (v3(*a) + h) * D
    skull = join(0.030, ell(s(0, 0.05, 0.02), q(0.36, 0.33, 0.42)), ell(s(0, 0.02, 0.62), q(0.285, 0.185, 0.50)), ell(s(0, 0.01, 1.12), q(0.240, 0.160, 0.260)), *[ell(s(x * 0.24, -0.02, 0.20), q(0.18, 0.17, 0.26)) for x in (-1, 1)],
                 *[lock(curve([s(x * 0.19, 0.180, 0.82), s(x * 0.29, 0.275, 0.56), s(x * 0.34, 0.325, 0.28), s(x * 0.34, 0.36, 0.02)], 7), np.array([0.050, 0.085, 0.095, 0.070]) * D) for x in (-1, 1)], *[ell(s(x * 0.125, 0.125, 1.20), q(0.075, 0.065, 0.095)) for x in (-1, 1)])
    skull = cut(0.012, skull, *[ell(s(x * 0.355, 0.155, 0.46), q(0.085, 0.080, 0.125)) for x in (-1, 1)], *[ell(s(x * 0.155, 0.135, 1.285), q(0.030, 0.026, 0.040)) for x in (-1, 1)], lambda p: p[:, 1] - (-0.075 - 0.05 * step(0.5, 0.0, p[:, 2] / D - HEAD)) * D)

    def face(p, n):
        z, x, y = p[:, 2] / D - HEAD, np.abs(p[:, 0]) / D, p[:, 1] / D
        c = mix(tiled(flank, p), back, step(-0.1, 0.8, n[:, 1])) * (0.80 + 0.28 * noise(p * v3(60, 60, 45)))[:, None]
        ring = np.hypot((z - 0.46) / 0.15, (y - 0.155) / 0.10)
        c = mix(c, dark, 0.9 * step(1.15, 0.85, ring) * step(0.20, 0.25, x))
        c = mix(c, dark, step(0.055, 0.035, np.sqrt((x - 0.165) ** 2 + (y - 0.135) ** 2 + (z - 1.275) ** 2)))
        c = mix(c, belly * 0.92, 0.75 * step(0.035, -0.045, y) * step(0.10, 0.30, z) * (n[:, 1] > -0.7))        # pale lips
        return mix(c, col("7d2a30"), step(-0.6, -0.85, n[:, 1]))
    who.add(clay(skull, s(-0.6, -0.40, -0.50), s(0.6, 0.55, 1.48), 0.0092, 1700), face, who.one("Head"), form=None, angle=70, clean=True, fine=1.8, name="skull")
    for x in (-1, 1):
        def ridged(p, n):
            return mix(mix(tiled(horn, p), dark, step(-0.05, -0.75, p[:, 2] / D - HEAD) * 0.0 + step(0.75, 0.35, p[:, 1] / D) * 0.65), horn * 0.6, 0.6 * step(0.3, 0.8, np.sin(p[:, 2] / D * 34)))
        g = lock(curve([s(x * 0.20, 0.26, 0.06), s(x * 0.36, 0.50, -0.24), s(x * 0.52, 0.66, -0.66), s(x * 0.56, 0.80, -1.12), s(x * 0.44, 1.06, -1.50)], 10), np.array([0.150, 0.138, 0.110, 0.072, 0.010]) * D)
        who.add(clay(g, s(x * 0.38 - 0.42, 0.05, -1.7), s(x * 0.38 + 0.42, 1.2, 0.30), 0.0135, 330), ridged, who.one("Head"), form=g, angle=180, clean=True, name="horn")
        for a, b, c_, r in (((0.31, 0.02, 0.0), (0.52, 0.06, -0.26), (0.66, 0.13, -0.64), 0.098), ((0.28, -0.11, 0.06), (0.44, -0.16, -0.14), (0.52, -0.20, -0.42), 0.070)):
            m = lambda k: s(x * k[0], k[1], k[2])
            who.add(sweep(curve([m(a), m(b), m(c_)], 6), np.array([r, r * 0.72, 0.006]) * D, sides=8), lambda p, n: mix(tiled(horn, p), dark, 0.6 * step(0.52, 0.30, np.abs(p[:, 0]) / D)), who.one("Head"), angle=60, name="spike")
        for z, out, long, r in ((1.24, 0.135, 0.20, 0.042), (0.98, 0.205, 0.12, 0.034), (0.74, 0.225, 0.13, 0.034), (0.50, 0.235, 0.10, 0.032)):     # few teeth, and big
            t = s(x * out, -0.045, z)
            who.add(sweep([t, t + q(x * 0.012, -long * 0.6, 0.012), t + q(0, -long - 0.03, -0.015)], np.array([r, r * 0.75, 0.003]) * D, sides=6), col("f0e4c8"), who.one("Head"), angle=60, ao=0.4, clean=True, name="tooth")
    g = s(0, 0.13, 1.20)
    who.add(sweep(curve([g, g + q(0, 0.14, -0.02), g + q(0, 0.27, -0.14)], 5), np.array([0.075, 0.055, 0.005]) * D, sides=8), lambda p, n: horn * np.ones_like(p), who.one("Head"), angle=60, name="nosehorn")
    jaw = join(0.03, ell(s(0, -0.185, 0.14), q(0.285, 0.115, 0.28)), ell(s(0, -0.19, 0.62), q(0.225, 0.085, 0.50)), ell(s(0, -0.185, 1.02), q(0.185, 0.080, 0.22)))
    jaw = cut(0.010, jaw, lambda p: (-0.130 - p[:, 1] / D) * D, )
    who.add(clay(jaw, s(-0.36, -0.36, -0.22), s(0.36, -0.03, 1.32), 0.0092, 560), lambda p, n: mix(mix(mix(tiled(flank, p), belly, step(-0.2, -0.6, n[:, 1])), belly * 0.85, 0.7 * step(-0.215, -0.165, p[:, 1] / D)), col("8d343a"), step(0.6, 0.85, n[:, 1])), who.one("Jaw"), angle=60, clean=True, fine=1.6, name="jaw")
    g = lock(curve([s(0, -0.125, 0.12), s(0, -0.105, 0.50), s(0, -0.100, 0.82), s(0, -0.075, 1.04)], 7), np.array([0.09, 0.115, 0.095, 0.045]) * D, 0.4, [[0, 1.0, 0]] * 7)
    who.add(clay(g, s(-0.2, -0.25, -0.05), s(0.2, 0.0, 1.15), 0.0100, 150), col("cf6a68"), who.one("Jaw"), form=g, angle=180, clean=True, name="tongue")
    for x in (-1, 1):
        for z, out, long, r in ((1.10, 0.115, 0.16, 0.038), (0.86, 0.175, 0.10, 0.032), (0.62, 0.195, 0.11, 0.032)):
            t = s(x * out, -0.145, z)
            who.add(sweep([t, t + q(x * 0.010, long * 0.6, 0.010), t + q(0, long, 0)], np.array([r, r * 0.75, 0.003]) * D, sides=6), col("f0e4c8"), who.one("Jaw"), angle=60, ao=0.4, clean=True, name="tooth")
        who.add(sweep(curve([s(x * 0.09, -0.22, 0.74), s(x * 0.13, -0.37, 0.62), s(x * 0.13, -0.52, 0.42)], 5), np.array([0.055, 0.038, 0.004]) * D, sides=7), horn, who.one("Jaw"), angle=60, name="beard")

    # ---- wings
    def on_wing(p):
        sd = "L" if p[0] > 0 else "R"
        x = abs(p[0]) / D
        if x < 1.2:
            w = float(step(0.38, 0.75, x))
            return {"Chest": 1 - w, "W1" + sd: w}
        if x < 2.9:
            w = float(step(1.8, 2.4, x))
            return {"W1" + sd: 1 - w, "W2" + sd: w}
        w = float(step(3.4, 4.0, x))
        return {"W2" + sd: 1 - w, "W3" + sd: w}

    def sinew(p, n):
        return mix(tiled(flank, p), back, 0.6 * step(0.0, 0.8, n[:, 1])) * (0.82 + 0.30 * noise(p * 70))[:, None]
    x = 1                                                  # one wing; the other is its mirror
    a, e, w = q(0.42, 0.42, 0.95), q(2.1, 0.46, 0.70), q(3.7, 0.42, 1.35)
    tips = [q(7.4, 0.34, 0.10), q(6.8, 0.28, -1.85), q(5.35, 0.26, -3.05), q(3.55, 0.26, -3.25)]
    side = q(0.40, 0.18, -1.75)
    webs = []
    for n in range(3):
        u, v = np.meshgrid(np.linspace(0, 1, 8), np.linspace(0, 1, 9), indexing="ij")
        edge = tips[n] + (tips[n + 1] - tips[n]) * v[..., None]
        pts = w + (edge - w) * (u * (1 - 0.24 * np.sin(math.pi * v) * u))[..., None]
        pts[..., 1] -= 0.26 * D * np.sin(math.pi * v) * np.sin(math.pi * u * 0.75)
        webs.append((pts, u, v))
    u, v = np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, 1, 15), indexing="ij")
    t = v[..., None]
    front = np.where(t < 0.5, a + (e - a) * t * 2, e + (w - e) * (t * 2 - 1))
    behind = side + (tips[3] - side) * t
    pts = front + (behind - front) * (u * (1 - 0.26 * np.sin(math.pi * v) * u))[..., None]
    pts[..., 1] -= 0.30 * D * np.sin(math.pi * v) * np.sin(math.pi * u * 0.8)
    webs.append((pts, u, v))
    edges = [w] * 3
    for i, (pts, u, v) in enumerate(webs):
        def web(p, n, i=i):
            if i < 3:                                      # how far from the wrist, and between which fingers
                rel = p - w
                dirs = [np.arctan2(*(k - w)[[0, 2]]) for k in tips]
                ang = np.arctan2(rel[:, 0], rel[:, 2])
                across = np.clip((ang - dirs[i]) / (dirs[i + 1] - dirs[i]), 0, 1)
                far = np.linalg.norm(rel, axis=1) / (np.linalg.norm(tips[i] - w) * (1 - across) + np.linalg.norm(tips[i + 1] - w) * across)
            else:
                across = np.clip((p[:, 0] / D - 0.4) / 3.2, 0, 1)
                far = np.clip((1.0 - p[:, 2] / D) / 3.6, 0, 1)
            glow = np.sin(math.pi * across) * np.clip(0.30 + far * 0.8, 0, 1)
            c = mix(tiled(skin * 0.55, p), skin * 1.12, np.clip(glow, 0, 1))
            c = mix(c, col("e08a4e"), 0.45 * step(0.6, 1.0, glow))
            vein = np.abs(np.sin(across * 13 + 1.5 * np.sin(far * 7)))
            return mix(c, skin * 0.50, 0.40 * step(0.16, 0.04, vein) + 0.5 * step(0.74, 0.92, far))
        up = np.array(pts) + v3(0, 0.03 * D, 0)
        g, fc = slab(up, np.array(pts) - v3(0, 0.03 * D, 0))
        who.add((g, fix(g, fc)), web, on_wing, twin=True, angle=70, clean=True, fine=0.62, name="web")
    g = join(0.02, lock(curve([a - q(0.1, 0.05, 0), a + (e - a) * 0.40 + q(0, 0.08, 0), a + (e - a) * 0.75, e], 7), np.array([0.34, 0.31, 0.19, 0.19]) * D), lock(curve([e, e + (w - e) * 0.35 + q(0, 0.05, 0), w], 6), np.array([0.19, 0.185, 0.135]) * D))
    who.add(clay(g, q(-0.1, -0.1, 0.3), q(4.0, 1.0, 1.75), 0.0160, 520), sinew, on_wing, twin=True, form=g, angle=180, clean=True, name="wingarm")
    for n, tp in enumerate(tips):
        m = w + (tp - w) * 0.5 + q(0, 0.13, 0.12 if n == 0 else 0.0)
        who.add(sweep(curve([w, w + (m - w) * 0.5 + q(0, 0.05, 0), m, m + (tp - m) * 0.5 + q(0, 0.03, 0), tp], 9), np.array([0.115, 0.088, 0.095, 0.060, 0.050, 0.008]) * D, sides=7), sinew, on_wing, twin=True, angle=60, clean=True, name="finger")
    for at, b_, c_, r in ((w, (0.04, 0.16, 0.26), (0.12, 0.10, 0.62), 0.115), (e, (0.0, 0.10, -0.20), (0.04, 0.16, -0.50), 0.105)):
        who.add(sweep(curve([at, at + q(*b_), at + q(*c_)], 5), np.array([r, r * 0.7, 0.004]) * D, sides=7), horn, on_wing, twin=True, angle=60, name="claw")

    # ---- legs
    for hind in (False, True):
        one, two = ("L1", "L2") if hind else ("A1", "A2")
        hip, knee = [k[2] for k in bones if k[0] in (one + "L", two + "L")]
        k = (1.25 if hind else 1.0) * D
        foot = knee + q(0.03, -0.78, -0.10 if hind else 0.22)

        def hold(p, one=one, two=two, y=knee[1]):
            w_ = float(step(y + 0.12 * D, y - 0.12 * D, p[1]))
            sd = "L" if p[0] > 0 else "R"
            return {one + sd: 1 - w_, two + sd: w_}
        g = join(0.020, lock(curve([hip + q(-0.12, 0.18, 0), hip + q(0.02, -0.14, 0), hip + (knee - hip) * 0.55, knee, knee + (foot - knee) * 0.5, foot], 10), np.array([0.28, 0.33, 0.24, 0.17, 0.125, 0.120]) * k), ell(foot + q(0, -0.02, 0.05), v3(0.165, 0.10, 0.17) * k), *[lock([foot + q(d * 0.05, -0.02, 0.08), foot + q(d * 0.15, -0.06, 0.30)], np.array([0.085, 0.068]) * k) for d in (-1, 0, 1)], lock([foot, foot + q(0, -0.04, -0.22)], np.array([0.08, 0.055]) * k))
        lo, hi = np.minimum(np.minimum(hip, knee), foot), np.maximum(np.maximum(hip, knee), foot)
        who.add(clay(g, lo - q(0.5, 0.25, 0.55), hi + q(0.5, 0.65, 0.60), 0.0140, 620), sinew, hold, twin=True, form=g, angle=180, clean=True, name="leg")
        for d, zz in ((-1, 0.34), (0, 0.36), (1, 0.34), (0, -0.26)):
            t = foot + q(d * 0.165, -0.06, zz)
            sg = 1 if zz > 0 else -1
            who.add(sweep(curve([t, t + q(0, -0.03, 0.11 * sg), t + q(0, -0.19, 0.17 * sg)], 5), np.array([0.066, 0.048, 0.004]) * D, sides=6), dark, hold, twin=True, angle=60, name="claw")
    return who


BEASTS = {"cat": cat, "gargoyle": gargoyle, "dragon": dragon}
