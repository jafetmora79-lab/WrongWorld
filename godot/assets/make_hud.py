"""Draws the frames, boards and dials of the HUD and menus into assets/hud/.

    pip install numpy pillow scipy fonttools brotli
    python3 assets/make_hud.py

Each shape is a height map: light from the top left gives it its edges.
"""
import io, pathlib
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as nd

HERE = pathlib.Path(__file__).parent
OUT = HERE / "hud"
BRONZE, GOLD = (0.62, 0.42, 0.20), (0.98, 0.76, 0.30)


def noise(h, w, cell, seed, stretch=(1, 1)):
    """Smooth noise 0..1 that wraps round."""
    rng = np.random.default_rng(seed)
    total, size = np.zeros((h, w)), 0.0
    for k in range(4):
        gh = max(int(h / cell / stretch[0] * 2 ** k), 2)
        gw = max(int(w / cell / stretch[1] * 2 ** k), 2)
        grid = rng.random((gh, gw))
        y, x = np.mgrid[0:h, 0:w]
        layer = nd.map_coordinates(grid, [y * gh / h, x * gw / w], order=1, mode="grid-wrap")
        total += layer * 0.5 ** k
        size += 0.5 ** k
    return total / size


def rounded(h, w, inset, radius):
    """How far inside a rounded box each pixel is (negative outside)."""
    y, x = np.mgrid[0:h, 0:w] + 0.5
    dx = np.abs(x - w / 2) - (w / 2 - inset - radius)
    dy = np.abs(y - h / 2) - (h / 2 - inset - radius)
    return radius - np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) - np.minimum(np.maximum(dx, dy), 0)


def lit(height, strength=1.0):
    gy, gx = np.gradient(height)
    n = np.dstack([-gx * strength, -gy * strength, np.ones_like(height)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    light = np.array([-0.45, -0.65, 0.62])
    light /= np.linalg.norm(light)
    flat = light[2]
    shade = n @ light
    half = light + np.array([0, 0, 1.0])
    half /= np.linalg.norm(half)
    return shade / flat, np.clip(n @ half, 0, 1) ** 28


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def paint(colour, shade, shine=None, amount=0.0):
    out = np.asarray(colour, float) * np.ones(shade.shape + (3,)) * shade[..., None]
    if shine is not None:
        out += shine[..., None] * amount * np.array([1.0, 0.9, 0.7])
    return out


def over(low, low_a, high, high_a):
    a = high_a + low_a * (1 - high_a)
    c = (high * high_a[..., None] + low * (low_a * (1 - high_a))[..., None]) / np.maximum(a, 1e-6)[..., None]
    return c, a


def save(name, colour, alpha, half=2.0):
    data = (np.clip(np.dstack([colour, alpha]), 0, 1) * 255 + 0.5).astype(np.uint8)
    im = Image.fromarray(data, "RGBA")
    if half:
        # shrink with the edges weighted by how solid they are
        im = im.convert("RGBa").resize((int(im.width / half), int(im.height / half)), Image.LANCZOS).convert("RGBA")
    im.save(OUT / name, optimize=True)
    print(name, im.size)


def wood(h, w, seed, tone=(0.215, 0.135, 0.078), plank=0):
    grain = noise(h, w, 26, seed, (0.35, 9))
    fine = noise(h, w, 7, seed + 1, (0.4, 22))
    wave = np.sin((grain * 7 + fine * 1.5) * np.pi * 2) * 0.5 + 0.5
    height = wave * 0.9 + fine * 0.9
    shade, _ = lit(height, 0.55)
    v = 0.72 + 0.34 * grain + 0.20 * wave * fine
    colour = np.asarray(tone) * (v * shade)[..., None]
    colour[..., 0] += 0.02 * grain
    if plank:
        y = np.arange(h)[:, None] * np.ones((1, w))
        gap = np.abs((y + plank / 2) % plank - plank / 2)
        colour *= (0.35 + 0.65 * smooth(0, 7, gap))[..., None]
        colour *= (0.9 + 0.2 * np.random.default_rng(seed).random(h // plank + 2)[((y + plank / 2) // plank).astype(int)])[..., None]
    return colour


def metal(height, tone, seed, dent=0.5):
    h, w = height.shape
    shade, shine = lit(height + noise(h, w, 16, seed) * dent, 0.85)
    old = noise(h, w, 34, seed + 3)
    base = np.asarray(tone) * (0.72 + 0.5 * old)[..., None]
    return base * np.clip(shade, 0.25, 1.7)[..., None] + shine[..., None] * 0.5 * np.array([1, 0.88, 0.62])


def rim(d, wide):
    """A half-round moulding `wide` pixels across, seen from the edge inward."""
    t = np.clip(d / wide, 0, 1)
    return np.sqrt(np.clip(1 - (2 * t - 1) ** 2, 0, 1)) * wide * 0.5


def board(name, h, w, seed, radius=34, wide=15, tone=(0.215, 0.135, 0.078), trim=BRONZE, plank=0, corners=True, alpha=1.0, glow=0.0):
    d = rounded(h, w, 8, radius)
    body = wood(h, w, seed, tone, plank)
    inner = np.clip(d - wide, 0, None)
    body *= (0.45 + 0.55 * smooth(0, 26, inner))[..., None]             # the frame throws a shadow
    body *= (1.0 + 0.22 * smooth(40, 0, inner) * 0)[..., None]
    body += np.array([1.0, 0.72, 0.3]) * (glow * smooth(46, 0, inner))[..., None]
    a = smooth(-1, 1, d) * alpha
    frame = metal(rim(d, wide), trim, seed + 9)
    on = smooth(-1, 1, d) * smooth(1, -1, d - wide)
    frame *= (0.55 + 0.45 * smooth(0, 3, np.minimum(d, wide - d)))[..., None]
    colour, a = over(body, a, frame, on)
    if corners:
        y, x = np.mgrid[0:h, 0:w] + 0.5
        fx, fy = np.minimum(x, w - x), np.minimum(y, h - y)
        # a leaf-shaped plate in each corner, held by a rivet
        s = wide * 4.2
        plate = np.minimum(d, s - (fx + fy - 8) * 0.72 + 5 * np.cos((fx - fy) * 0.16))
        height = np.clip(plate, 0, 5) * 1.4
        r = np.hypot(fx - wide * 1.75 - 6, fy - wide * 1.75 - 6)
        height += np.sqrt(np.clip(1 - (r / 8.5) ** 2, 0, 1)) * 8
        leaf = metal(height, trim, seed + 21)
        leaf *= (0.5 + 0.5 * smooth(0, 3, plate))[..., None]
        colour, a = over(colour, a, leaf, smooth(-1, 1, plate) * smooth(-1, 1, d))
    save(name, colour, a)


def parchment(name, h, w, seed, tone=(0.905, 0.815, 0.62)):
    ragged = noise(h, w, 30, seed) * 12 + noise(h, w, 8, seed + 1) * 5
    d = rounded(h, w, 9, 16) - ragged + 6
    blots = noise(h, w, 90, seed + 2)
    fibre = noise(h, w, 6, seed + 3, (1, 5))
    v = 0.90 + 0.12 * blots + 0.09 * (fibre - 0.5)
    colour = np.asarray(tone) * v[..., None]
    burnt = smooth(26, 0, d + (blots - 0.5) * 16)
    colour = colour * (1 - burnt[..., None] * 0.55 * np.array([0.55, 0.85, 1.25]))
    shade, _ = lit(np.clip(d, 0, 5) * 0.8 + fibre * 0.8, 0.5)
    save(name, colour * np.clip(shade, 0.6, 1.15)[..., None], smooth(-1, 1.5, d))


def dial(name, size=560):
    """The ring round the map: a groove for how much of him is clean, studs, and a flat band for sun and moon."""
    y, x = np.mgrid[0:size, 0:size] + 0.5 - size / 2
    r = np.hypot(x, y)
    a = np.arctan2(y, x)
    outer, inner = size / 2 - 8, size / 2 - 62
    height = rim(outer - r, 16) + rim(r - inner, 14)
    groove = smooth(1, -1, np.abs(r - (inner + 27)) - 11)
    ring = metal(height, BRONZE, 5)
    ring = ring * (1 - groove[..., None]) + np.array([0.05, 0.075, 0.055]) * groove[..., None]
    ring *= (0.55 + 0.45 * smooth(0, 4, np.minimum(outer - r, r - inner)))[..., None]
    on = smooth(-1, 1, outer - r) * smooth(-1, 1, r - inner)
    # the map's edge falls into shade
    shade_a = smooth(inner - 34, inner, r) * smooth(inner + 2, inner, r) * 0.55
    colour, alpha = over(np.zeros((size, size, 3)), shade_a, ring, on)
    for k in range(12):
        t = k * np.pi / 6
        big = 10.5 if k % 3 == 0 else 6.0
        q = np.hypot(x - np.cos(t) * (outer - 9), y - np.sin(t) * (outer - 9))
        stud = metal(np.sqrt(np.clip(1 - (q / big) ** 2, 0, 1)) * big, GOLD if k % 3 == 0 else BRONZE, 40 + k, 0.2)
        colour, alpha = over(colour, alpha, stud, smooth(1, -1, q - big))
    save(name, colour, alpha, 1.34)
    print("  groove at", (inner + 27) / size, "wide", 22 / size, "map inside", inner / size)


def slot(name, on):
    """A hollow lined with dark green cloth: leather, wood and brass stand out on it."""
    n = 240
    d = rounded(n, n, 14, 46)
    wide = 16 if on else 12
    y, x = np.mgrid[0:n, 0:n] + 0.5
    weave = 0.93 + 0.07 * np.sin(x * 1.05) * np.sin(y * 1.05) + 0.10 * (noise(n, n, 20, 61) - 0.5)
    middle = np.exp(-((x - n / 2) ** 2 + (y - n * 0.46) ** 2) / (2 * 62.0 ** 2))[..., None]
    low, high = ((0.055, 0.125, 0.105), (0.36, 0.56, 0.36)) if on else ((0.040, 0.085, 0.075), (0.13, 0.23, 0.19))
    body = (np.array(low) * (1 - middle) + np.array(high) * middle) * weave[..., None]
    body *= (0.30 + 0.70 * smooth(0, 30, d - wide))[..., None]
    a = smooth(-1, 1, d)
    frame = metal(rim(d, wide), GOLD if on else BRONZE, 63)
    frame *= (0.55 + 0.45 * smooth(0, 3, np.minimum(d, wide - d)))[..., None]
    colour, a = over(body, a, frame, smooth(-1, 1, d) * smooth(1, -1, d - wide))
    if on:
        halo = np.exp(np.minimum(d, 0) / 6.0) * 0.6
        colour, a = over(np.ones((n, n, 3)) * np.array([1.0, 0.78, 0.3]), halo * (d < 1), colour, a)
    save(name, colour, a)


def logo():
    from fontTools.ttLib import TTFont
    font = TTFont(HERE / "fonts/alegreya-latin-800-normal.woff2")
    font.flavor = None
    raw = io.BytesIO()
    font.save(raw)
    h, w = 520, 2560
    im = Image.new("L", (w, h))
    face = ImageFont.truetype(io.BytesIO(raw.getvalue()), 330)
    ImageDraw.Draw(im).text((w / 2, h / 2 - 20), "Don’t Wake Him", 255, face, anchor="mm")
    mask = np.asarray(im) / 255.0
    d = nd.distance_transform_edt(mask > 0.5)
    out = nd.distance_transform_edt(mask <= 0.5)
    # carved stone letters
    rough = noise(h, w, 40, 91) * 5 + noise(h, w, 9, 92) * 2.4
    height = np.sqrt(np.clip(d, 0, 22) * 22) * 0.95 + rough
    shade, shine = lit(nd.gaussian_filter(height, 1.0), 0.8)
    y, x = np.mgrid[0:h, 0:w]
    warm = smooth(400, 110, y)[..., None]
    stone = (np.array([0.70, 0.52, 0.34]) * (1 - warm) + np.array([1.0, 0.86, 0.60]) * warm) * (0.78 + 0.3 * noise(h, w, 60, 93))[..., None]
    colour = stone * np.clip(shade, 0.3, 1.6)[..., None] + shine[..., None] * 0.25
    a = nd.gaussian_filter((mask > 0.5).astype(float), 0.8)
    # moss: grows up from the feet of the letters and hangs on their edges
    clump = noise(h, w, 46, 95) * 0.6 + noise(h, w, 15, 96) * 0.4
    low = smooth(250, 410, y)
    grow = clump + low * 0.38 - smooth(300, 100, y) * 0.16
    thick = np.clip((grow - 0.60) * 90, -30, 14)
    near = 13 * low + 3 - out + d.clip(0, 1) * 99
    m = np.minimum(thick, near)
    leaf = noise(h, w, 7, 97) * 9 + noise(h, w, 16, 98) * 12
    mshade, _ = lit(np.clip(m, 0, 12) * 1.3 + leaf, 0.6)
    tint = noise(h, w, 28, 99)[..., None]
    moss = (np.array([0.13, 0.30, 0.04]) * (1 - tint) + np.array([0.47, 0.70, 0.14]) * tint) * np.clip(mshade, 0.35, 1.7)[..., None]
    colour, a = over(colour, a, moss, smooth(-1, 2, m + (leaf - 10) * 0.5))
    # dark behind, so it reads over any sky
    solid = nd.gaussian_filter((a > 0.5).astype(float), 5)
    dark = np.clip(solid * 2.4, 0, 1) * 0.85
    drop = nd.shift(nd.gaussian_filter((a > 0.5).astype(float), 14), (12, 5)) * 0.75
    colour, a = over(np.ones((h, w, 3)) * np.array([0.05, 0.05, 0.035]), np.maximum(dark, drop), colour, a)
    save("logo.png", colour, a)


def face(name, moon):
    """The sun and the moon that ride round the dial."""
    n = 96
    y, x = np.mgrid[0:n, 0:n] + 0.5 - n / 2
    r = np.hypot(x, y)
    a = np.arctan2(y, x)
    if moon:
        d = np.minimum(30 - r, np.hypot(x - 13, y + 7) - 25)
        tone = (0.80, 0.88, 1.0)
        height = np.clip(d, 0, 9) * 1.2
    else:
        d = np.maximum(21 - r, 31 + 9 * np.cos(a * 8) - r - 6)
        tone = GOLD
        height = np.sqrt(np.clip(1 - (r / 20) ** 2, 0, 1)) * 12 + np.clip(d, 0, 4) * 0.8
    colour = metal(height, tone, 111, 0.15)
    on = smooth(-1, 1, d)
    dark = smooth(-7, -2, d) * 0.9
    save(name, *over(np.ones((n, n, 3)) * np.array([0.06, 0.05, 0.04]), dark, colour, on))


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    board("panel.png", 1024, 1024, 11, 44, 18, plank=128)
    board("board.png", 200, 480, 21, 34, 11, corners=False, tone=(0.17, 0.112, 0.068), alpha=0.94)
    board("board_gold.png", 200, 480, 21, 34, 13, corners=False, tone=(0.235, 0.155, 0.082), trim=GOLD, glow=0.13)
    board("button.png", 176, 720, 31, 30, 12, tone=(0.255, 0.16, 0.09), corners=False)
    board("button_on.png", 176, 720, 31, 30, 14, tone=(0.40, 0.255, 0.13), trim=GOLD, corners=False, glow=0.16)
    parchment("parchment.png", 320, 960, 51)
    dial("dial.png")
    slot("slot.png", False)
    slot("slot_on.png", True)
    face("sun.png", False)
    face("moon.png", True)
    logo()
