"""Kind faces. One smooth form for the head, eyes that lie flush in it, a painted
smile, a few broad locks of hair. No sockets, no eyeballs, no open mouth.

How she still blinks: each eye is a shallow dome on a small ball hidden in the
head; the lid is a piece of the same ball, turned up out of sight inside the
forehead, and the game's blink rolls it down over the eye.
How she still talks: the mouth is a flat rose shape the game keeps squeezed to a
line, lying on the painted smile in the same colour, until she speaks.
"""
from body import *  # noqa: F403

BALL = 0.070                      # the ball an eye lies on


def soft_head(who, skull, low, low_at, k=0.09, nose=(0.013, 0.012, 0.013), nose_at=1.566, nose_out=0.006, ears=True, tris=1500, chin=None):
    parts = [ell(who.c, v3(*skull)), ell(v3(0, *low_at), v3(*low))]
    f = join(k, *parts)
    if chin:
        f = join(0.05, f, ell(v3(0, *chin[:2]), v3(chin[2], chin[2] * 0.8, chin[2] * 0.8)))
    z = who._front(f, nose_at)
    if nose:
        f = join(0.020, f, ell(v3(0, nose_at, z + nose_out - nose[2] * 0.55), v3(*nose)))
    if ears:
        for x in (-1, 1):
            f = join(0.014, f, ell(v3(x * (skull[0] - 0.004), who.eye[1] - 0.030, -0.006), v3(0.018, 0.031, 0.023), turned(y=x * 20)))
    who.skull = v3(*skull)
    who.head_shape = f
    who.nose = v3(0, nose_at, z + nose_out)
    who.mouth_z = who._front(f, who.mouth[1])
    who.bones[6][2] = (0, who.mouth[1], who.mouth_z)
    who.soft_parts = (f, tris)
    return f


def paint_head(who, skin, extra, blush=(0.074, 1.558, 0.030, 0.50), tint="e8806a"):
    f, tris = who.soft_parts
    rose = col(tint)

    def paint(p, n):
        c = tiled(skin, p)
        bx, by, wide, much = blush
        for x in (-1, 1):
            q = v3(x * bx, by, who._front(f, by, x * bx))
            c = mix(c, rose, much * bell(np.linalg.norm((p - q) * v3(1, 1.2, 0.8), axis=-1), wide))
            c = mix(c, rose, 0.22 * bell(np.linalg.norm(p - v3(x * who.skull[0], who.eye[1] - 0.02, 0), axis=-1), 0.022))
        c = mix(c, rose, 0.20 * bell(np.linalg.norm(p - who.nose, axis=-1), 0.014))
        return extra(p, c)
    who.add(clay(f, v3(-0.19, 1.38, -0.19), v3(0.19, 1.83, 0.22), 0.0062, tris), paint, who.one("Head"), fine=2.3, angle=180, ao=0.22, name="head", form=f, clean=True)


def smile(p, y, wide, curve_, thick):
    """1 along a closed smile, fading at the corners."""
    u = p[:, 0] / wide
    t = thick * (1 - 0.45 * np.clip(np.abs(u), 0, 1) ** 2)
    d = np.abs(p[:, 1] - y - curve_ * u ** 2)
    return step(t + 0.0011, t - 0.0004, d) * step(1.05, 0.90, np.abs(u)) * (p[:, 2] > 0.05)


def arc(p, x, y, wide, rise, thick, tilt=0.0, taper=0.6):
    """A painted stroke over an eye or for a brow; mirrored to both sides."""
    u = (np.abs(p[:, 0]) - x) / wide
    t = thick * (1 - taper * np.clip(np.abs(u), 0, 1) ** 1.5)
    d = np.abs(p[:, 1] - (y + rise * (1 - u ** 2) + tilt * u))
    return step(t + 0.0010, t - 0.0005, d) * step(1.04, 0.92, np.abs(u)) * (p[:, 2] > 0.03)


def flat_eyes(who, half, paint, proud=0.0036, cover=1.16):
    """An oval lens in the face, and the lid that rolls over it."""
    ex, ey, _ = who.eye
    f, (w, h) = who.head_shape, half
    front = who._front(f, ey, ex)
    side = who._front(f, ey, ex + 0.01) - who._front(f, ey, ex - 0.01)
    lean = math.atan2(-side, 0.02) * 0.85                 # turned with the face
    axle = v3(ex, ey, front + proud - BALL)
    who.bones[5][2] = (0, axle[1], axle[2])
    rise = who._front(f, ey + h * 0.8, ex) - who._front(f, ey - h * 0.8, ex)
    turn = turned(y=math.degrees(lean)) @ turned(x=math.degrees(math.atan2(rise, h * 1.6)))
    # turned about the front of the eye, so the lid's hinge stays level
    out = lambda q: (q - v3(0, 0, BALL)) @ turn.T + v3(0, 0, BALL) + axle

    def dome(r, w, h, rings=4, sides=24):
        a = np.arange(sides) * TAU / sides
        pts = [np.array([[0, 0, r]])]
        for t in np.linspace(0, 1, rings + 1)[1:]:
            x, y = np.sin(a) * w * t, np.cos(a) * h * t
            pts.append(np.stack([x, y, np.sqrt(np.maximum(r * r - x * x - y * y, 0))], 1))
        back = pts[-1] * v3(1.0, 1.0, 1) - v3(0, 0, 0.006)
        v = np.vstack(pts + [back])
        fs = [[0, 1 + (i + 1) % sides, 1 + i] for i in range(sides)]
        for k in range(rings):
            s = 1 + k * sides
            fs += [[s + i, s + (i + 1) % sides, s + sides + (i + 1) % sides, s + sides + i] for i in range(sides)]
        return v, fs
    v, fs = dome(BALL, w, h)
    v = out(v)
    ways = lambda p: ((p - axle - v3(0, 0, BALL)) @ turn + v3(0, 0, BALL))[:, :2] / v3(w, h, 1)[:2]
    who.add((v, fix(v, fs)), lambda p, n: paint(ways(p)), who.one("Head"), fine=5.0, ao=0.0, twin=True, angle=180, name="eye", clean=True)
    v, fs = dome(BALL + 0.0014, w * cover, h * cover, 4, 20)
    v = out(v)
    up = turned(x=-math.degrees(1.15))                    # rolled up inside the forehead till she blinks
    v = (v - axle) @ up.T + axle
    skin, line = who.lid_colours

    def lid(p, n):
        q = ways((p - axle) @ up + axle)
        low = q[:, 1] * h + h * 0.72 * np.sqrt(np.clip(1 - (q[:, 0] / 1.1) ** 2, 0, 1))
        return mix(tiled(skin, p), line, step(0.0034, 0.0020, np.abs(low)) * step(1.06, 0.96, np.abs(q[:, 0])))
    fs = fix(v, fs)
    # shaded like the face it closes over, so only the lash line shows
    who.add((v, fs), lid, who.one("Lids"), fine=2.5, ao=0.0, twin=True, angle=180, name="lid", clean=True, form=lambda p: f((p - axle) @ up + axle))


def soft_mouth(who, colour, wide=0.0150, tall=0.0150, lift=0.0030):
    """A round open smile: flat on top along the painted line, full below."""
    f, my = who.head_shape, who.mouth[1]
    x = np.linspace(-1, 1, 11)
    top = np.stack([x * wide, lift * x ** 2 + 0.0008], 1)
    low = np.stack([x * wide, lift * x ** 2 - tall * np.sqrt(np.maximum(1 - x ** 2, 0)) ** 0.9], 1)
    rows = [top, top * 0.5 + low * 0.5, low]
    v = np.vstack([[[a, my + b, who._front(f, my + b, a) + 0.0030] for a, b in r] for r in rows])
    fs = [[r * 11 + k, r * 11 + 11 + k, r * 11 + 12 + k, r * 11 + 1 + k] for r in range(2) for k in range(10)]
    deep = colour * 0.62

    def paint(p, n):
        return mix(tiled(deep, p), col("d47a6c"), step(my - tall * 0.50, my - tall * 0.66, p[:, 1]) * bell(p[:, 0], wide * 0.8))
    who.add((v, fs), paint, who.one("Mouth"), ao=0.0, fine=2.5, name="mouth", clean=True, form=f)


def soft_hair(who, fs, colour, lo, hi, tris, k=0.012, hold=None, name="hair", tone=0.10, angle=180, form=True, h=0.0058, window=None):
    f = join(k, *fs)
    if window:                                            # one clean hairline, cut last
        f = cut(0.016, f, window)
    c = col(colour)
    line = grooves(fs)

    def paint(p, n):
        a = np.arctan2(p[:, 0], p[:, 2])
        s = noise(np.stack([a * 5, p[:, 1] * 5, p[:, 2] * 5], 1))
        out = mix(tiled(c * (1 - tone), p), np.clip(c * (1 + tone), 0, 1), step(0.25, 0.75, s))
        out = mix(out, np.clip(c * 1.22 + 0.02, 0, 1), 0.40 * step(0.35, 0.95, n[:, 1]))
        out = mix(out, c * 0.52, 0.60 * line(p) * step(-0.075, -0.030, p[:, 2]))
        return mix(out, c * 0.70, 0.35 * step(1.60, 1.40, p[:, 1]))
    who.add(clay(f, v3(*lo), v3(*hi), h, tris), paint, hold or who.one("Head"), fine=1.0, angle=angle, ao=0.5, name=name, form=f if form else None, clean=True)


def opening(who, top, wide, low=1.44, deep=0.15, z=0.12):
    """The smooth window the face looks out of."""
    return ell(v3(0, (top + low) / 2, z), v3(wide, (top - low) / 2, deep))


def braid(who, colour, path, r, n, tone=0.10, k=0.008, form=True, angle=180, fine=0.0):
    """Few, fat, soft plaits, and a gold tie."""
    path = curve(path, n + 2)
    way = unit(np.gradient(path, axis=0))
    fs = []
    for i in range(1, n + 1):
        s = 1 if i % 2 else -1
        side = unit(np.cross(way[i], [0, 0, 1.0]))
        big = r * (1 - 0.40 * (i / n) ** 1.5)
        a, b = path[i] - way[i] * big * 0.75 + side * s * big * 0.38, path[i] + way[i] * big * 0.70 - side * s * big * 0.30
        fs.append(lock([a, (a + b) / 2, b], [big * 0.72, big * 0.98, big * 0.66]))
    end = path[-1]
    fs.append(lock([path[-2], end, end + way[-1] * 0.050], [r * 0.42, r * 0.50, r * 0.12]))
    hold = lambda p: {"Head": float(step(1.38, 1.52, p[1])), "Chest": 1 - float(step(1.38, 1.52, p[1]))}
    lo, hi = path.min(0) - 0.09, path.max(0) + 0.09
    soft_hair(who, fs, colour, lo, hi, 720, k, hold, "tail", tone, angle, form, h=0.0065)
    t = path[-2] * 0.4 + end * 0.6
    f = ell(t, v3(r * 0.62, r * 0.30, r * 0.62))
    who.add(clay(f, t - 0.05, t + 0.05, 0.006, 90), col("dda83c"), hold, form=f, name="tie", clean=True)


TAIL = [[-0.060, 1.545, -0.125], [-0.125, 1.500, -0.112], [-0.155, 1.440, -0.050], [-0.156, 1.392, 0.040], [-0.138, 1.305, 0.118], [-0.122, 1.205, 0.158]]


def parted(who, x0, top, wide, low=1.40):
    """The window for the face, meeting in a point at the parting, x0 to one side."""
    def f(p):
        t = np.clip((p[:, 1] - low) / (top - low), 0, 1.2)
        half = wide * np.sqrt(np.maximum(1 - t ** 2.1, 0)) + 0.002
        mid = x0 * t ** 2
        side = np.abs(p[:, 0] - mid) - half
        return np.maximum(np.maximum(side, p[:, 1] - top) * 0.8, 0.012 - p[:, 2])
    return f


def swept(who, x0, rows, r, k=1.06, flat=0.55, puff=0.05):
    """Broad locks combed from the parting, over the temples and round to the nape."""
    out = []
    for x in (-1, 1):
        for start, over, side, back, wide in rows:
            at = lambda az, el, k: who.on_head(az, el, k)
            path = curve([at(x0 * 7 * math.cos(start) + x * 0.06, start, k), at(x * over[0] + x0 * 2, over[1], k + puff * 0.7), at(x * side[0], side[1], k + puff), at(x * back[0], back[1], k)], 10)
            out.append(lock(path, np.array([0.45, 1.0, 1.05, 0.60]) * r * wide, flat, who.c))
    return out


def grooves(fs, width=0.007):
    """1 where two locks meet, for a soft painted line between them."""
    def f(p):
        d = np.sort(np.stack([g(p) for g in fs]), 0)
        return step(width, width * 0.15, d[1] - d[0])
    return f


def ring(p, x, y, w, h, grow, thick, low=0.0, flick=0.0):
    """A stroke along the top of an eye, thickest over the middle, running out at the corners."""
    dx, dy = (np.abs(p[:, 0]) - x) / w, (p[:, 1] - y) / h
    dy = dy - flick * np.clip(dx, 0, 2) ** 3
    rho = np.hypot(dx, dy)
    a = np.clip((dy / np.maximum(rho, 1e-6) - low) / (1 - low), 0, 1)
    t = thick * np.sqrt(a) / h
    return step(t + 0.05, t - 0.03, np.abs(rho - grow)) * step(0.0, 0.10, a) * (p[:, 2] > 0.03)


COMBED = [
    (1.02, (0.50, 0.66), (1.16, 0.16), (1.75, -0.38), 0.95),
    (1.26, (0.80, 0.98), (1.55, 0.42), (2.20, -0.28), 1.15),
    (1.55, (1.70, 1.22), (2.15, 0.66), (2.70, -0.10), 1.25),
]


def minimal(who):
    """A. As few lines as a face can have."""
    skin, hair = col("f0bf9b"), "a34a35"
    who.eye = (0.050, 1.592, 0.020)
    who.lid_colours = (skin, col("5a352b"))
    soft_head(who, (0.143, 0.156, 0.143), (0.121, 0.106, 0.118), (1.555, 0.012), nose=(0.0110, 0.0085, 0.010), nose_at=1.562, nose_out=0.0050, ears=False, tris=1300)
    line, brow = col("a5564a"), col("8d4a36")

    def drawn(p, c):
        c = mix(c, line, 0.95 * smile(p, who.mouth[1], 0.024, 0.0080, 0.0021))
        return mix(c, brow, 0.85 * arc(p, 0.052, 1.634, 0.017, 0.0050, 0.0026))
    paint_head(who, skin, drawn, blush=(0.082, 1.556, 0.024, 0.48))
    dark = col("33211c")
    flat_eyes(who, (0.0138, 0.0190), lambda q: mix(tiled(dark, q), col("fff6ea"), step(0.30, 0.20, np.hypot((q[:, 0] - 0.26), (q[:, 1] - 0.42) * 1.35))))
    soft_mouth(who, line)
    cap_ = ell(who.c + v3(0, 0.006, -0.012), who.skull * 1.10)
    fs_nape = ell(v3(0, 1.530, -0.050), v3(0.112, 0.104, 0.098))     # down to the nape
    rows = [(1.05, (0.62, 0.70), (1.35, 0.14), (1.95, -0.36), 1.35), (1.50, (1.35, 1.10), (2.05, 0.52), (2.60, -0.16), 1.6)]
    fs = [join(0.03, cap_, fs_nape)] + swept(who, 0.0, rows, 0.040, k=1.05, flat=0.45, puff=0.03)
    soft_hair(who, fs, hair, (-0.21, 1.42, -0.21), (0.21, 1.87, 0.20), 1200, k=0.018, tone=0.04, window=parted(who, 0.0, 1.722, 0.142))
    braid(who, hair, TAIL, 0.043, 6, tone=0.04, k=0.010)


def cartoon(who):
    """B. The painted reference: warm, bright, a little lift at the corners."""
    skin, hair = col("efba93"), "8f3a28"
    x0 = 0.034
    who.eye = (0.0515, 1.597, 0.020)
    who.lid_colours = (skin * v3(0.98, 0.95, 0.94), col("4a2a22"))
    soft_head(who, (0.136, 0.158, 0.143), (0.100, 0.106, 0.110), (1.546, 0.018), k=0.10, nose=(0.0130, 0.0105, 0.0130), nose_at=1.562, nose_out=0.0110, tris=1500, chin=(1.462, 0.074, 0.030))
    line, brow, lash = col("9c473d"), col("6e2f22"), col("38201a")
    W, H = 0.0200, 0.0232

    def drawn(p, c):
        c = mix(c, col("d8745f"), 0.50 * bell((p[:, 1] - who.mouth[1] + 0.0060) / 0.0045, 1) * bell(p[:, 0], 0.013) * (p[:, 2] > 0.05))
        c = mix(c, line, 0.95 * smile(p, who.mouth[1], 0.0260, 0.0085, 0.0020))
        c = mix(c, brow, 0.92 * arc(p, 0.054, 1.641, 0.0215, 0.0050, 0.0040, tilt=-0.0014, taper=0.5))
        c = mix(c, skin * v3(0.84, 0.70, 0.64), 0.55 * ring(p, who.eye[0], who.eye[1], W, H, 1.34, 0.0010, 0.35))
        return mix(c, lash, ring(p, who.eye[0], who.eye[1], W, H, 1.04, 0.0036, 0.02, 0.10))
    paint_head(who, skin, drawn, blush=(0.080, 1.553, 0.028, 0.42))
    iris, pupil, white = col("5d3420"), col("23130e"), col("f4e9dc")

    def eye(q):
        r = np.hypot((q[:, 0] + 0.03) / 0.74, (q[:, 1] - 0.02) / 0.90)
        c = mix(tiled(white, q), white * v3(0.82, 0.74, 0.72), step(0.20, 0.95, q[:, 1]))
        c = mix(c, iris, step(1.04, 0.96, r))
        c = mix(c, col("8f5733"), 0.55 * step(1.0, 0.6, r) * step(-0.05, -0.70, q[:, 1]))
        c = mix(c, pupil, step(0.62, 0.52, r))
        c = mix(c, lash, 0.85 * step(0.86, 0.96, np.hypot(q[:, 0], q[:, 1])) * step(0.0, 0.35, q[:, 1]))
        return mix(c, v3(1, 0.98, 0.94), step(0.23, 0.15, np.hypot((q[:, 0] - 0.22), (q[:, 1] - 0.38) * 1.2)))
    flat_eyes(who, (W, H), eye, cover=1.50)
    soft_mouth(who, line)
    cap_ = ell(who.c + v3(0, 0.006, -0.014), who.skull * 1.09)
    fs_nape = ell(v3(0, 1.530, -0.050), v3(0.112, 0.104, 0.098))     # down to the nape
    fs = [join(0.03, cap_, fs_nape)] + swept(who, x0, COMBED, 0.040, k=1.07, flat=0.55, puff=0.055)
    soft_hair(who, fs, hair, (-0.22, 1.42, -0.23), (0.22, 1.89, 0.20), 1800, k=0.005, tone=0.08, window=parted(who, x0, 1.734, 0.133))
    braid(who, hair, TAIL, 0.046, 7, k=0.004, tone=0.08)


def wooden(who):
    """C. Turned from a block and painted by hand."""
    skin, hair = col("e2ae7e"), "8c412c"
    who.eye = (0.052, 1.592, 0.020)
    who.lid_colours = (skin, col("5a3527"))
    soft_head(who, (0.146, 0.154, 0.142), (0.126, 0.110, 0.124), (1.550, 0.006), k=0.07, nose=(0.0150, 0.0135, 0.0145), nose_at=1.560, nose_out=0.0125, ears=False, tris=1300)
    line, brow = col("86402f"), col("673022")

    def drawn(p, c):
        for x in (-1, 1):                                 # cheeks put on with a round brush
            q = v3(x * 0.084, 1.550, who._front(who.head_shape, 1.550, x * 0.084))
            c = mix(c, col("d2654a"), 0.50 * step(0.026, 0.015, np.linalg.norm(p - q, axis=-1)))
        c = mix(c, line, smile(p, who.mouth[1], 0.0280, 0.0100, 0.0024))
        c = mix(c, brow, arc(p, 0.053, 1.634, 0.021, 0.0075, 0.0032, taper=0.8))
        wave = np.sin(p[:, 0] * 230 + 9.0 * noise(p * v3(11, 8, 11)) + p[:, 2] * 60)
        return c * (1 - 0.045 * step(0.2, 1.0, wave))[:, None]
    paint_head(who, skin, drawn, blush=(0.082, 1.556, 0.02, 0.0))
    dark = col("2b1a15")
    flat_eyes(who, (0.0150, 0.0195), lambda q: mix(tiled(dark, q), col("f7ead2"), step(0.27, 0.19, np.hypot((q[:, 0] - 0.26), (q[:, 1] - 0.40) * 1.3))))
    soft_mouth(who, line)
    cap_ = ell(who.c + v3(0, 0.006, -0.012), who.skull * 1.09)
    fs_nape = ell(v3(0, 1.530, -0.050), v3(0.112, 0.104, 0.098))     # down to the nape
    fs = [join(0.03, cap_, fs_nape)] + swept(who, 0.0, COMBED, 0.042, k=1.06, flat=0.75, puff=0.04)
    soft_hair(who, fs, hair, (-0.22, 1.42, -0.22), (0.22, 1.89, 0.20), 1500, k=0.0015, tone=0.05, form=False, angle=38, window=parted(who, 0.0, 1.722, 0.142))
    braid(who, hair, TAIL, 0.045, 6, tone=0.05, k=0.0015, form=False, angle=38)


def soft_hand(who, size, wood=False):
    """A mitten with the fingers hinted at."""
    s, x, y = size, who.sx + 0.044, 0.80
    at = lambda dx, dy, dz: v3(x + dx * s, y + dy * s, 0.012 + dz * s)
    palm = [lock([at(0, 0.035, 0), at(0, -0.02, 0)], [0.028 * s, 0.032 * s]), ell(at(0, -0.045, 0), v3(0.026, 0.046, 0.040) * s)]
    for z, l in ((0.024, 0.052), (0.0, 0.060), (-0.023, 0.050)):
        palm.append(lock([at(0.003, -0.060, z), at(-0.003, -0.066 - l * 0.6, z), at(-0.016, -0.066 - l, z * 0.92)], [0.0195 * s, 0.0185 * s, 0.0150 * s]))
    thumb = lock([at(-0.004, -0.020, 0.028), at(-0.010, -0.050, 0.048), at(-0.015, -0.074, 0.050)], [0.018 * s, 0.0165 * s, 0.0140 * s])
    f = join(0.012, join(0.030 if wood else 0.010, *palm), thumb)
    skin = who.lid_colours[0] if not wood else col("e2ae7e")
    who.add(clay(f, at(-0.06, -0.16, -0.075), at(0.06, 0.06, 0.09), 0.006 * s, 260), lambda p, n: mix(tiled(skin, p), col("e8806a"), 0.16 * step(y - 0.07, y - 0.13, p[:, 1])), who.paired("Hand"), twin=True, angle=180, form=f, ao=0.35, clean=True, name="hand")
    who.skin = skin


FACES = {"a": minimal, "b": cartoon, "c": wooden}
