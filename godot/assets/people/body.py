"""What every body in the valley shares: the bones, the face, hands, boots, sleeves, and the paint for cloth and leather."""
from sculpt import *  # noqa: F403

LINEN, LEATHER, DARK, GOLD, IRON = col("e9dcbc"), col("7a4a2b"), col("4a2f20"), col("e0ab3c"), col("8b8f98")


class Body(Person):
    """The parts everybody needs. Things in pairs are made on their left (+x) and mirrored."""

    def __init__(self, name, skin, shoulder=0.185, head=(0.148, 0.165, 0.148), head_y=1.632, eye=(0.056, 1.628, 0.034), mouth_y=1.527, blush=0.34, big=1.12, down=0.034):
        self.skin, self.sx, self.skull, self.hy, self.eye = col(skin), shoulder, v3(*head), head_y, eye
        self.c = v3(0, head_y, 0)
        self.blush = mix(self.skin, col("d8503c"), blush)
        s = shoulder
        self.eye_z = head[2] * 0.90 - eye[2] * 0.66
        self.mouth = v3(0, mouth_y, 0)
        bones = [["Hips", "", (0, 0.93, 0)], ["Spine", "Hips", (0, 1.0, 0)], ["Chest", "Spine", (0, 1.16, 0)], ["Neck", "Chest", (0, 1.37, 0)],
                 ["Head", "Neck", (0, 1.43, 0)], ["Lids", "Head", (0, eye[1], self.eye_z)], ["Mouth", "Head", (0, mouth_y, 0.128)], ["Beard", "Head", (0, 1.51, 0.10)], ["Hat", "Head", (0, head_y + 0.20, -0.03)]]
        for side, x in (("R", -1), ("L", 1)):
            bones += [["Arm" + side, "Chest", (x * s, 1.29, 0)], ["Fore" + side, "Arm" + side, (x * (s + 0.030), 1.03, 0)], ["Hand" + side, "Fore" + side, (x * (s + 0.040), 0.80, 0.01)]]
        for side, x in (("R", -1), ("L", 1)):
            bones += [["Thigh" + side, "Hips", (x * 0.095, 0.89, 0)], ["Shin" + side, "Thigh" + side, (x * 0.1, 0.48, 0)], ["Foot" + side, "Shin" + side, (x * 0.1, 0.09, -0.01)]]
        super().__init__(name, bones)
        self.short = True
        self.big, self.down = big, down

    # ---- what holds what

    @staticmethod
    def one(bone):
        return lambda p: {bone: 1.0}

    @staticmethod
    def paired(bone):
        return lambda p: {bone + ("L" if p[0] > 0 else "R"): 1.0}

    @staticmethod
    def trunk(p):
        y = p[1]
        if y < 1.08:
            w = float(step(0.94, 1.08, y))
            return {"Hips": 1 - w, "Spine": w}
        if y < 1.33:
            w = float(step(1.08, 1.22, y))
            return {"Spine": 1 - w, "Chest": w}
        w = float(step(1.36, 1.41, y))
        return {"Chest": 1 - w, "Neck": w}

    @staticmethod
    def arm(p):
        s, y = "L" if p[0] > 0 else "R", p[1]
        if y > 1.18:
            w = float(step(1.27, 1.38, y)) * 0.6
            return {"Arm" + s: 1 - w, "Chest": w}
        if y > 0.90:
            w = float(step(0.97, 1.09, y))
            return {"Fore" + s: 1 - w, "Arm" + s: w}
        w = float(step(0.785, 0.815, y))
        return {"Hand" + s: 1 - w, "Fore" + s: w}

    @staticmethod
    def leg(p):
        s, y = "L" if p[0] > 0 else "R", p[1]
        if y > 0.7:
            w = float(step(0.82, 0.96, y))
            return {"Thigh" + s: 1 - w, "Hips": w}
        if y > 0.3:
            w = float(step(0.42, 0.54, y))
            return {"Shin" + s: 1 - w, "Thigh" + s: w}
        w = float(step(0.08, 0.15, y))
        return {"Foot" + s: 1 - w, "Shin" + s: w}

    def hem(self, p):
        y = p[1]
        loose = float(1 - step(0.68, 0.93, y)) * 0.92 if self.short else float(1 - step(0.35, 0.92, y)) * 0.72
        left = float(step(-0.16, 0.16, p[0]))
        return {"Hips": 1 - loose, "ThighL": loose * left, "ThighR": loose * (1 - left)}

    def dress(self, p):
        return self.hem(p) if p[1] < 0.93 else self.trunk(p)

    # ---- the head

    def on_head(self, az, el, k=1.0):
        """A place on the skull: az 0 is the front, + toward their left; el is up; radians."""
        az, el = np.asarray(az, float), np.asarray(el, float)
        return self.c + np.stack([np.cos(el) * np.sin(az), np.sin(el), np.cos(el) * np.cos(az)], -1) * self.skull * k

    def face(self, jaw=(0.112, 0.105, 0.112), jaw_at=(1.535, 0.018), cheek=0.052, chin=0.040, chin_out=0.0, nose=(0.024, 0.030, 0.0), nose_kind="round", brow=0.010, ears=1.0, tris=1700, paint=None, gaunt=0.0):
        ex, ey, er = self.eye
        ez = self.eye_z
        sk = self.skull
        parts = [ell(self.c, sk), ell(v3(0, jaw_at[0], jaw_at[1]), jaw)]
        parts += [ell(v3(x * (0.078 - gaunt * 0.6), 1.572 + gaunt, sk[2] * 0.62), v3(cheek, cheek * 0.85, cheek)) for x in (-1, 1)]
        parts.append(ell(v3(0, jaw_at[0] - jaw[1] * 0.80, jaw_at[1] + jaw[2] * 0.62 + chin_out), v3(chin, chin * 0.8, chin * 0.8)))
        if brow:
            parts.append(lock([[-0.085, ey + er * 1.20, sk[2] * 0.70], [0, ey + er * 1.30, sk[2] * 0.93], [0.085, ey + er * 1.20, sk[2] * 0.70]], [brow, brow * 1.6, brow]))
        f = join(0.045, *parts)
        f = cut(0.016, f, *[ell(v3(x * ex, ey, ez + er * 0.45), v3(er * 1.06, er * 1.04, er * 1.0)) for x in (-1, 1)])
        w, l, drop = nose
        base, fz = ey - 0.052, sk[2] * 0.985
        if nose_kind == "round":
            bits = [lock([[0, ey + 0.004, fz - 0.010], [0, base + 0.018, fz + l * 0.45], [0, base, fz + l * 0.72]], [w * 0.45, w * 0.62, w * 0.86]), ell(v3(0, base - drop, fz + l * 0.80), v3(w, w * 0.86, w * 0.86))]
            bits += [ell(v3(x * w * 0.66, base - 0.002 - drop * 0.6, fz + l * 0.30), v3(w * 0.46, w * 0.40, w * 0.55)) for x in (-1, 1)]
        else:                                             # a hawk's
            bits = [lock([[0, ey + 0.016, fz - 0.012], [0, ey - 0.016, fz + l * 0.55], [0, base - drop * 0.5, fz + l * 0.80], [0, base - drop, fz + l * 0.70]], [w * 0.42, w * 0.60, w * 0.55, w * 0.36])]
            bits += [ell(v3(x * w * 0.62, base - 0.002, fz + l * 0.26), v3(w * 0.42, w * 0.36, w * 0.6)) for x in (-1, 1)]
        f = join(0.014, f, join(0.010, *bits))
        # the lips, a soft fold
        my, mz = self.mouth[1], self._front(f, self.mouth[1])
        f = join(0.008, f, lock([[-0.016, my - 0.012, mz - 0.008], [0, my - 0.014, mz - 0.006], [0.016, my - 0.012, mz - 0.008]], [0.004, 0.008, 0.004]))
        if ears:
            for x in (-1, 1):
                at = v3(x * sk[0] * 0.985, ey - 0.018, -0.006)
                ear = cut(0.010, ell(at + v3(x * 0.008, 0, 0), v3(0.016, 0.037 * ears, 0.026 * ears), turned(y=x * 22)), ell(at + v3(x * 0.024, 0.002, 0.008), v3(0.012, 0.022 * ears, 0.013 * ears)))
                f = join(0.010, f, ear)
        self.head_shape = f
        self.mouth_z = mz
        self.bones[6][2] = (0, my, mz)
        skin, blush = self.skin, self.blush

        def flesh(p, n):
            c = np.tile(skin, (len(p), 1))
            for x in (-1, 1):
                c = mix(c, blush, 0.62 * bell(np.linalg.norm((p - v3(x * 0.088, 1.566, sk[2] * 0.72)) * v3(1, 1.15, 0.8), axis=-1), 0.042))
                c = mix(c, blush * 0.92, 0.45 * bell(np.linalg.norm(p - v3(x * sk[0], ey - 0.016, 0), axis=-1), 0.030))
                c = mix(c, skin * v3(0.80, 0.70, 0.70), 0.42 * bell(np.linalg.norm((p - v3(x * ex, ey + 0.004, ez + er)) * v3(1, 0.9, 0.7), axis=-1), er * 1.35))
            c = mix(c, blush, 0.42 * bell(np.linalg.norm(p - v3(0, base - drop, fz + l), axis=-1), 0.026))
            lip = bell(p[:, 1] - (my - 0.010 + 6.0 * p[:, 0] ** 2), 0.010) * bell(p[:, 0], 0.030) * (p[:, 2] > 0.05)
            c = mix(c, mix(skin, col("b8453c"), 0.55), lip * 0.55)
            line = bell(p[:, 1] - (my + 5.0 * p[:, 0] ** 2), 0.0034) * step(0.036, 0.026, np.abs(p[:, 0])) * (p[:, 2] > 0.05)
            c = mix(c, skin * 0.36, line * 0.85)
            c = mix(c, skin * v3(0.86, 0.80, 0.80), step(1.50, 1.42, p[:, 1]) * 0.5)
            return paint(p, n, c) if paint else c
        self.add(clay(f, v3(-0.19, 1.38, -0.19), v3(0.19, 1.83, 0.24), 0.0062, tris), flesh, self.one("Head"), fine=1.75, angle=80, name="head")

    def _front(self, f, y, x=0.0):
        z = np.linspace(0.02, 0.24, 200)
        d = f(np.stack([np.full(200, x), np.full(200, y), z], 1))
        return float(z[np.where(d < 0)[0].max()])

    def eyes(self, iris, white="f4efe4", look=0.0, big=0.74, droop=0.60, lash=0.85):
        ex, ey, er = self.eye
        ez = self.eye_z
        iris, white = col(iris), col(white) * 0.95
        at = v3(ex, ey, ez)
        gaze = unit(v3(-0.05 + look, -0.02, 1.0))
        spark = [unit(gaze + v3(0.17, 0.24, 0)), unit(gaze + v3(-0.14, -0.20, 0))]

        def paint(p, n):
            w = unit(p - at)
            d = np.arccos(np.clip(w @ gaze, -1, 1))
            c = np.tile(white, (len(p), 1))
            c = mix(c, white * v3(0.72, 0.66, 0.70), step(0.10, 0.75, w[:, 1]))
            c = mix(c, iris * 0.42, step(big + 0.035, big - 0.02, d))
            c = mix(c, mix(np.tile(iris * 0.8, (len(p), 1)), np.clip(iris * 1.5 + 0.05, 0, 1), step(0.25, -0.45, w[:, 1])), step(big - 0.05, big - 0.12, d))
            c = mix(c, col("120d0c"), step(big * 0.70 + 0.03, big * 0.70 - 0.03, d))
            c = mix(c, v3(1, 1, 1), step(0.135, 0.095, np.arccos(np.clip(w @ spark[0], -1, 1))))
            return mix(c, v3(1, 1, 1), 0.55 * step(0.075, 0.04, np.arccos(np.clip(w @ spark[1], -1, 1))))
        a = np.arange(14) * TAU / 14
        rings = [at + er * np.stack([np.cos(u) * np.sin(a), np.full(14, np.sin(u)), np.cos(u) * np.cos(a)], -1) for u in np.linspace(-1.35, 1.35, 9)]
        v = np.vstack(rings)
        self.add((v, fix(v, grid_faces(9, 14) + [list(range(14))[::-1], list(range(112, 126))])), paint, self.one("Head"), fine=2.6, ao=0.35, twin=True, name="eye")
        # the lid: a half shell that rolls down over it to blink
        r = er + 0.0032
        tip = turned(x=-math.degrees(droop))
        a = np.linspace(-1.9, 1.9, 13)
        up = np.linspace(0, 1.45, 5)
        shell = lambda k: np.stack([np.stack([np.cos(u) * np.sin(a), np.full(13, np.sin(u)), np.cos(u) * np.cos(a)], -1) for u in up]) * k @ tip.T + at
        tone = mix(self.skin, self.blush, 0.22)

        def lid(p, n):
            w = (p - at) @ tip / r
            return mix(np.tile(tone * 0.93, (len(p), 1)), self.skin * 0.20, step(0.17, 0.07, w[:, 1]) * lash)
        self.add(slab(shell(r + 0.002), shell(r - 0.002)), lid, self.one("Lids"), fine=1.6, ao=0.5, twin=True, name="lid")

    def speak(self):
        """The dark that opens in the mouth; the game stretches it as they talk."""
        v = nets(ell(v3(0, self.mouth[1], self.mouth_z - 0.0045), v3(0.019, 0.020, 0.0065)), v3(-0.03, self.mouth[1] - 0.03, self.mouth_z - 0.02), v3(0.03, self.mouth[1] + 0.03, self.mouth_z + 0.01), 0.005)
        self.add(thin(*v, 90), col("431512"), self.one("Mouth"), ao=0, name="mouth")

    def brows(self, colour, thick=0.0085, wide=0.036, lift=0.0, inner=0.0, outer=-0.006, bush=1.0):
        ex, ey, er = self.eye
        y = ey + er * 1.42 + lift
        pts = []
        for dx, dy in ((-wide, inner), (-wide * 0.3, 0.004 + inner * 0.4), (wide * 0.35, 0.003 + outer * 0.2), (wide * 1.05, outer - 0.004)):
            p = v3(ex + dx, y + dy, 0)
            p[2] = self._front(self.head_shape, p[1], p[0]) + thick * 0.25
            pts.append(p)
        f = lock(curve(pts, 7), [thick * 0.85, thick * 1.1 * bush, thick, thick * 0.35], 0.75, self.c)
        c = col(colour)
        self.add(clay(f, v3(0, y - 0.04, 0.02), v3(0.13, y + 0.05, 0.2), 0.0042, 220), lambda p, n: mix(np.tile(c, (len(p), 1)), c * 0.7, 0.5 + 0.5 * np.sin(p[:, 0] * 700 + p[:, 1] * 400)), self.one("Head"), twin=True, angle=80, name="brow")

    def neck(self, r=0.060, soft=False):
        self.add(Loft([[1.31, r * 1.2, r * 1.1], [1.38, r, r], [1.49, r * 0.95, r * 0.95, 0, 0.006]]).mesh([1.31, 1.36, 1.42, 1.49], 14), (self.skin if soft else self.skin * v3(0.93, 0.88, 0.88)), lambda p: {"Neck": 1.0} if p[1] > 1.36 else {"Chest": 1.0}, clean=soft, ao=0.5 if soft else 1.0, name="neck")

    def strands(self, colour, scale=1.0, tone=0.30):
        """Hair paint: long soft streaks, darker at the root."""
        c = col(colour)

        def paint(p, n):
            a = np.arctan2(p[:, 0], p[:, 2])
            s = noise(np.stack([a * 9 * scale, p[:, 1] * 6, p[:, 2] * 9], 1)) * 0.65 + noise(np.stack([a * 26 * scale, p[:, 1] * 9, p[:, 2] * 16], 1)) * 0.35
            return mix(np.tile(c * (1 - tone * 0.8), (len(p), 1)), np.clip(c * (1 + tone) + 0.03, 0, 1), step(0.25, 0.75, s))
        return paint

    def hair(self, colour, fs, lo, hi, tris, k=0.007, hold=None, h=0.0065, name="hair"):
        self.add(clay(join(k, *fs), v3(*lo), v3(*hi), h, tris), self.strands(colour), hold or self.one("Head"), fine=1.1, angle=70, name=name)

    # ---- limbs

    def hand(self, colour=None, size=1.0, tris=340, glove=False):
        """Relaxed, thumb to the front. `glove` is leather."""
        s, x, y = size, self.sx + 0.044, 0.80
        at = lambda dx, dy, dz: v3(x + dx * s, y + dy * s, 0.012 + dz * s)
        fs = [lock([at(0, 0.035, 0), at(0, -0.01, 0)], [0.030 * s, 0.034 * s]), ell(at(0.001, -0.040, 0.0), v3(0.027, 0.045, 0.042) * s)]
        for n, (z, l, r) in enumerate(((0.030, 0.060, 0.0145), (0.010, 0.070, 0.0155), (-0.011, 0.064, 0.0148), (-0.030, 0.050, 0.0128))):
            fs.append(lock([at(0.004, -0.070, z), at(0.004, -0.070 - l * 0.45, z * 1.05), at(-0.010, -0.070 - l * 0.85, z * 1.0), at(-0.022, -0.070 - l * 1.02, z * 0.95)], [r * s, r * s, r * 0.95 * s, r * 0.8 * s]))
        thumb = lock([at(-0.004, -0.020, 0.030), at(-0.010, -0.052, 0.052), at(-0.016, -0.082, 0.056)], [0.018 * s, 0.0165 * s, 0.013 * s])
        f = join(0.010, join(0.0045, *fs), thumb)
        c = self.skin if colour is None else colour

        def paint(p, n):
            out = np.tile(c, (len(p), 1))
            if colour is None:
                out = mix(out, self.blush, 0.45 * step(y - 0.075 * s, y - 0.135 * s, p[:, 1]))
            return out
        self.add(clay(f, at(-0.06, -0.16, -0.075), at(0.06, 0.06, 0.09), 0.0056 * s, tris), paint, self.paired("Hand"), fine=1.0, angle=75, twin=True, name="hand")

    def boots(self, colour, size=1.0, tall=0.36, cuff=0.045, shaft=0.070, tris=540, sole=None):
        s = size
        x, c = 0.103, col(colour)
        sole = c * 0.45 if sole is None else col(sole)
        leg = lock([[x, tall, -0.008], [x, 0.22, -0.012], [x, 0.10, -0.014]], [shaft, shaft * 0.93, shaft * 0.86])
        foot = [ell(v3(x, 0.066 * s, -0.022), v3(0.056, 0.062, 0.062) * s), ell(v3(x + 0.004, 0.056 * s, 0.050 * s), v3(0.052, 0.050, 0.078) * s), ell(v3(x + 0.006, 0.050 * s, 0.108 * s), v3(0.056, 0.046, 0.054) * s)]
        folds = lambda p: 0.0035 * np.sin((p[:, 1] - 0.4 * p[:, 2]) * 95) * bell(p[:, 1] - 0.135, 0.055)
        up = join(0.035, leg, *foot)
        f = lambda p: np.maximum(np.maximum(up(p) + folds(p), 0.016 - p[:, 1]), p[:, 1] - tall)

        def paint(p, n):
            out = np.tile(c, (len(p), 1))
            out = mix(out, c * 0.62, step(0.14, 0.02, p[:, 1]) * 0.8)
            out = mix(out, np.clip(c * 1.35, 0, 1), 0.55 * bell(p[:, 1] - 0.075, 0.03) * step(0.08, 0.14, p[:, 2]))
            return mix(out, c * 0.55, 0.8 * bell(p[:, 2] - 0.066 * s - 0.25 * (0.09 - p[:, 1]), 0.0035) * step(0.10, 0.09, p[:, 1]))      # the seam of the toecap
        hold = lambda p: self.leg(p)
        self.add(clay(f, v3(x - 0.10, 0.0, -0.11), v3(x + 0.10, tall + 0.01, 0.20), 0.0085, tris), paint, hold, twin=True, angle=60, name="boot")
        under = join(0.03, ell(v3(x, 0.0, -0.024), v3(0.060, 0.4, 0.066) * s), ell(v3(x + 0.005, 0, 0.082 * s), v3(0.062, 0.4, 0.084) * s))
        plate = lambda p: np.maximum(under(p * v3(1, 0, 1)), np.abs(p[:, 1] - 0.012) - 0.012 - 0.008 * (p[:, 2] < -0.02))
        self.add(clay(plate, v3(x - 0.09, -0.012, -0.11), v3(x + 0.09, 0.045, 0.19), 0.0075, 150), sole, self.paired("Foot"), twin=True, angle=40, ao=0.7, name="sole")
        if cuff:
            top = Loft([[tall - cuff, shaft * 1.10, shaft * 1.10, x, -0.008], [tall - cuff * 0.5, shaft * 1.20, shaft * 1.20, x, -0.008], [tall + 0.006, shaft * 1.16, shaft * 1.16, x, -0.008]])
            self.add(top.mesh([tall - cuff, tall - cuff * 0.8, tall - 0.004, tall + 0.008], 16, bottom=True), np.clip(c * 1.18, 0, 1), hold, twin=True, angle=45, name="cuff")

    def trousers(self, colour, wide=0.082, low=0.30, top=0.92, puff=0.0):
        x = 0.098
        l = Loft([[low, wide * 0.80, wide * 0.80, x, -0.006], [low + 0.10, wide * (0.90 + puff), wide * (0.92 + puff), x, -0.002], [0.50, wide * (0.94 + puff), wide * 0.98, x, 0.0], [0.70, wide * 1.10, wide * 1.18, x, 0], [top, wide * 1.12, wide * 1.35, x * 0.92, -0.004]],
                 fold=lambda a, y: 1 + 0.035 * np.sin(a * 2 + y * 60) * bell(y - 0.47, 0.07))
        c = col(colour)
        self.add(l.mesh(np.linspace(low, top, 9), 14, top=False), lambda p, n: weave(p, c, 0.05), self.leg, twin=True, name="leg")

    def sleeve(self, rows, colour, fold=None, sides=16, ys=None, tuck=0.0, paint=None, top=True, box=2.0, name="sleeve"):
        """Rows of [y, across, deep, x from the shoulder, z]."""
        l = Loft([[r[0], r[1], r[2], self.sx + r[3], r[4] if len(r) > 4 else 0.0] for r in rows], box, fold)
        ys = np.linspace(l.rows[0, 0], l.rows[-1, 0], 11) if ys is None else ys
        self.add(l.mesh(ys, sides, top=top, bottom=not tuck, tuck=tuck), colour if paint is None else paint, self.arm, twin=True, name=name)
        return l


# ---------- cloth, leather, straw ----------

def tiled(c, p):
    return np.tile(c, (len(p), 1))


def weave(p, c, much=0.07, fine=1.0):
    """Homespun: threads you half see."""
    a = np.arctan2(p[:, 0], p[:, 2]) * 0.2
    t = np.sin(p[:, 1] * 900 * fine) * 0.5 + np.sin(a * 900 * fine) * 0.5
    s = noise(np.stack([a * 120, p[:, 1] * 14, p[:, 2] * 3], 1)) - 0.5
    return np.clip(tiled(c, p) * (1 + t * much * 0.5 + s * much * 3.0)[:, None], 0, 1)


def worn(p, c, much=0.5):
    """Leather: rubbed pale here and there."""
    s = noise(p * 34) * 0.6 + noise(p * 90) * 0.4
    return mix(tiled(c * 0.88, p), np.clip(c * 1.45 + 0.02, 0, 1), step(0.52, 0.85, s) * much)


def stitches(d, along, wide=0.0022, every=0.016):
    """1 on a dashed line where d is 0."""
    return step(wide * 1.5, wide * 0.7, np.abs(d)) * (np.modf(np.abs(along / every))[0] < 0.62)


def motif(s, t, kind="flower"):
    """An embroidered figure, s and t about -1..1."""
    r = np.hypot(s, t)
    if kind == "flower":
        a = np.arctan2(t, s)
        return ((r < 0.42 + 0.30 * np.cos(a * 4)) & (r > 0.12)) | (np.abs(np.abs(s) + np.abs(t) - 0.98) < 0.10)
    if kind == "cross":
        return (np.abs(np.abs(s) - np.abs(t)) < 0.16) & (r < 0.85)
    if kind == "star":
        a = np.arctan2(t, s)
        return r < 0.30 + 0.45 * np.abs(np.cos(a * 2)) ** 5
    return np.abs(t - 0.45 * np.sin(s * math.pi)) < 0.13


def row_of(u, y, at, tall, wide, kind="flower"):
    """A border of them, along u, `wide` apart."""
    k = np.round(u / wide)
    s, t = (u / wide - k) * 2, (y - at) / (tall * 0.5)
    even = motif(s, t, kind)
    return even & (np.abs(t) < 1.05)


def buckle(who, l, a, y, tall, wide, hold, out=0.012, colour=GOLD):
    p = l.at(a, y, out)
    q = l.at(a, y, out + 0.02)
    turn = turned(y=math.degrees(math.atan2(*(unit(q - p)[[0, 2]]))))
    t = 0.0085
    bits = [block((wide, t, 0.010), (0, tall / 2 - t / 2, 0), bevel=0.0025), block((wide, t, 0.010), (0, -tall / 2 + t / 2, 0), bevel=0.0025), block((t, tall, 0.010), (wide / 2 - t / 2, 0, 0), bevel=0.0025), block((t, tall, 0.010), (-wide / 2 + t / 2, 0, 0), bevel=0.0025), block((wide * 0.5, t * 0.7, 0.010), (wide * 0.12, 0, 0.003), bevel=0.0015)]
    v, f = merge(*bits)
    who.add((v @ turn.T + p, f), lambda p_, n: mix(tiled(colour, p_), np.clip(colour * 1.4 + 0.1, 0, 1), step(0.0, 0.8, n[:, 1])), hold, angle=30, ao=0.6, fine=1.2, name="buckle")


def pouch(who, at, size, turn, colour, hold, flap=0.55, clasp=GOLD):
    """A belt bag: body, flap, clasp."""
    w, h, d = size
    r = turned(y=turn)
    put = lambda g: (g[0] @ r.T + np.asarray(at, float), g[1])
    body = clay(join(0.012, rbox(v3(0, 0, 0), v3(w, h, d) / 2, 0.016), ell(v3(0, -h * 0.18, d * 0.12), v3(w * 0.50, h * 0.36, d * 0.55))), -v3(w, h, d) * 0.75, v3(w, h, d) * 0.75, 0.008, 260)
    c = col(colour)
    who.add(put(body), lambda p, n: worn(p, c), hold, angle=55, name="pouch")
    u, t = np.meshgrid(np.linspace(-1, 1, 7), np.linspace(0, 1, 6))
    low = h * flap * (1 - 0.30 * u ** 2)
    y = h * 0.53 - np.maximum(t - 0.25, 0) / 0.75 * low
    z = np.where(t < 0.25, -d * 0.5 + d * 1.08 * t / 0.25, d * 0.58 + 0.006 * np.sin(np.clip(t - 0.25, 0, 1) * 4))
    y = y + np.where(t < 0.25, 0.006 * np.sin(t / 0.25 * math.pi), 0)
    sheet = np.stack([u * w * 0.54, y, z], -1)[::-1]
    back = np.stack([u * w * 0.54, y - np.where(t < 0.3, 0.008, 0), z - np.where(t < 0.3, 0, 0.008)], -1)[::-1]
    edge = lambda p, n: worn(p, np.clip(c * 1.22, 0, 1))
    who.add(put(slab(sheet, back)), edge, hold, angle=50, name="flap")
    who.add(put(block((w * 0.17, h * 0.24, 0.010), (0, h * 0.53 - h * flap * 0.92, d * 0.60 + 0.004), bevel=0.003)), clasp, hold, angle=30, ao=0.6, name="clasp")
