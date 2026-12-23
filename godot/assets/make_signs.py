"""Draws the ancient signs carved into the guardians, and the moon sponge's picture.

    pip install pillow numpy; python3 -I godot/assets/make_signs.py

Red is the carving, green the same carving blurred (its glow).
"""
import math
import pathlib
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = pathlib.Path(__file__).parent
BIG, SMALL = 1024, 256


def arc(cx, cy, r, a, b, n=40):
    return [(cx + r * math.cos(math.radians(a + (b - a) * i / n)), cy + r * math.sin(math.radians(a + (b - a) * i / n))) for i in range(n + 1)]


def spiral(turns, r0, r1, start=0, n=120):
    return [((r0 + (r1 - r0) * i / n) * math.cos(math.radians(start) + turns * math.tau * i / n),
             (r0 + (r1 - r0) * i / n) * math.sin(math.radians(start) + turns * math.tau * i / n)) for i in range(n + 1)]


# strokes in a circle of radius 1; y points down
SIGNS = {
    # three signs that bind a limb: two halves held shut
    "bind0": [[(0, -.55), (0, .55)], arc(0, -.28, .26, 200, 520), arc(0, .28, .26, 20, 340), [(-.42, 0), (.42, 0)], [(-.42, -.14), (-.42, .14)], [(.42, -.14), (.42, .14)]],
    "bind1": [[(-.34, -.5), (.34, -.5)], [(-.34, .5), (.34, .5)], [(-.28, -.48), (.28, .48)], [(.28, -.48), (-.28, .48)], arc(-.44, 0, .13, 0, 360), arc(.44, 0, .13, 0, 360)],
    "bind2": [[(-.3, -.5), (-.3, .5)], [(.3, -.5), (.3, .5)], [(-.3, -.22), (.3, .06)], [(-.3, .1), (.3, .38)], [(0, -.58), (0, -.3)], [(0, .42), (0, .6)]],
    # a root driving down
    "root": [[(0, -.58), (0, .1)], [(0, .1), (-.36, .5)], [(0, .1), (.36, .5)], [(0, .1), (0, .58)], arc(0, -.28, .3, 150, 390), [(-.2, .32), (-.44, .28)], [(.2, .32), (.44, .28)]],
    # the wicked wizard's own seal
    "seal": [arc(0, .12, .4, 0, 180), [(-.4, .12), (-.52, -.5)], [(.4, .12), (.52, -.5)], [(-.4, .12), (-.16, -.12), (0, -.56), (.16, -.12), (.4, .12)], arc(0, .14, .1, 0, 360), [(0, .5), (0, .64)]],
    "flame": [[(0, .5), (-.32, .2), (-.24, -.12), (0, -.58), (.24, -.12), (.32, .2), (0, .5)], [(0, .3), (-.1, .1), (0, -.16), (.1, .1), (0, .3)]],
    "wind": [spiral(2.2, .05, .55), [(.55, .0), (.55, .3)]],
    "joint": [arc(-.14, 0, .4, 60, 300), arc(.14, 0, .4, -120, 120), arc(0, 0, .1, 0, 360)],
    "find": [[(0, -.58), (0, .58)], [(-.58, 0), (.58, 0)], arc(0, 0, .28, 0, 360), [(-.33, -.33), (-.2, -.2)], [(.33, -.33), (.2, -.2)], [(-.33, .33), (-.2, .2)], [(.33, .33), (.2, .2)]],
    "face": [arc(0, .32, .68, 208, 332), arc(0, -.32, .68, 28, 152), arc(0, 0, .17, 0, 360)],
}


def carve(name, strokes):
    rng = random.Random(name)
    im = Image.new("L", (BIG, BIG), 0)
    pen = ImageDraw.Draw(im)
    put = lambda x, y: (BIG / 2 + x * BIG * .46, BIG / 2 + y * BIG * .46)

    def stroke(points, width):
        # hand cut: the width wanders and the ends are blunt
        for a, b in zip(points, points[1:]):
            steps = max(int(math.dist(a, b) * 60), 1)
            for i in range(steps + 1):
                f = i / steps
                w = width * BIG * .5 * (1 + rng.uniform(-.14, .14))
                x, y = put(a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f)
                pen.ellipse([x - w, y - w, x + w, y + w], fill=255)

    for part in range(3):                      # a ring worn through in three places
        stroke(arc(0, 0, .92, part * 120 + 8, part * 120 + 110), .028)
    stroke(arc(0, 0, .74, 0, 360, 90), .016)
    for n in range(24):
        a = math.radians(n * 15)
        deep = .80 if n % 3 else .765
        stroke([(deep * math.cos(a), deep * math.sin(a)), (.87 * math.cos(a), .87 * math.sin(a))], .014 if n % 3 else .022)
    for s in strokes:
        stroke([(x * 1.02, y * 1.02) for x, y in s], .036)
    # bend it a little so nothing is ruler straight
    grid = np.random.default_rng(rng.randrange(9999))
    warp = [np.asarray(Image.fromarray(grid.uniform(-1, 1, (9, 9)).astype("f4")).resize((BIG, BIG), Image.BICUBIC)) * 11 for _ in range(2)]
    y, x = np.mgrid[0:BIG, 0:BIG]
    src = np.asarray(im)
    im = Image.fromarray(src[np.clip((y + warp[0]).astype(int), 0, BIG - 1), np.clip((x + warp[1]).astype(int), 0, BIG - 1)])
    line = im.resize((SMALL, SMALL), Image.LANCZOS)
    glow = line.filter(ImageFilter.GaussianBlur(7)).point(lambda v: min(255, int(v * 1.7)))
    Image.merge("RGB", (line, glow, Image.new("L", line.size, 0))).save(HERE / "signs" / f"{name}.png")
    return line


def sponge():
    k = 4
    im = Image.new("RGBA", (256 * k, 256 * k), (0, 0, 0, 0))
    pen = ImageDraw.Draw(im)
    box = lambda x0, y0, x1, y1: [v * k for v in (x0, y0, x1, y1)]
    pen.rounded_rectangle(box(28, 96, 228, 206), 40 * k, fill=(74, 132, 176, 255))
    pen.rounded_rectangle(box(28, 84, 228, 186), 40 * k, fill=(142, 206, 236, 255))
    pen.rounded_rectangle(box(40, 90, 216, 134), 22 * k, fill=(176, 226, 246, 255))
    rng = random.Random(4)
    for _ in range(26):
        x, y, r = rng.uniform(46, 210), rng.uniform(100, 176), rng.uniform(3, 9)
        pen.ellipse(box(x - r, y - r * .8, x + r, y + r * .8), fill=(92, 158, 200, 255))
    for x, y, r in ((72, 74, 24), (112, 56, 30), (154, 72, 22), (188, 54, 16), (92, 30, 13)):
        pen.ellipse(box(x - r, y - r, x + r, y + r), fill=(236, 249, 255, 235))
        pen.ellipse(box(x - r * .5, y - r * .6, x - r * .05, y - r * .15), fill=(255, 255, 255, 255))
        pen.arc(box(x - r, y - r, x + r, y + r), 20, 120, fill=(150, 205, 232, 255), width=3 * k)
    im.resize((256, 256), Image.LANCZOS).save(HERE / "icons" / "sponge.png")


if __name__ == "__main__":
    (HERE / "signs").mkdir(exist_ok=True)
    lines = [carve(n, s) for n, s in SIGNS.items()]
    sponge()
    import sys
    if len(sys.argv) > 1:                      # a sheet to look at
        sheet = Image.new("L", (SMALL * 5, SMALL * 2))
        for i, l in enumerate(lines):
            sheet.paste(l, (i % 5 * SMALL, i // 5 * SMALL))
        sheet.save(sys.argv[1])
