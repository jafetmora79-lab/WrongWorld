"""The picture for Bodkin's runes: a carved stone with a glowing sign.
    python3 -I assets/make_rune_icon.py assets/icons"""
import sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter

SIZE, BIG = 224, 4
S = SIZE * BIG
stone = [(62, 26), (118, 14), (170, 34), (194, 92), (182, 160), (140, 206), (84, 204), (40, 168), (28, 96)]
mask = Image.new("L", (S, S))
ImageDraw.Draw(mask).polygon([(x * BIG, y * BIG) for x, y in stone], fill=255)
mask = mask.filter(ImageFilter.GaussianBlur(26)).point(lambda v: 255 if v > 128 else 0)
shade = Image.new("L", (S, S))
ImageDraw.Draw(shade).ellipse((10 * BIG, -30 * BIG, 190 * BIG, 170 * BIG), fill=255)
shade = shade.filter(ImageFilter.GaussianBlur(120))
body = Image.composite(Image.new("RGB", (S, S), (150, 158, 164)), Image.new("RGB", (S, S), (74, 80, 92)), shade)
sign = Image.new("L", (S, S))
d = ImageDraw.Draw(sign)
for a, b in [((112, 56), (112, 168)), ((112, 56), (150, 92)), ((150, 92), (112, 118)), ((112, 96), (76, 72)), ((112, 168), (78, 142))]:
    d.line([(a[0] * BIG, a[1] * BIG), (b[0] * BIG, b[1] * BIG)], fill=255, width=13 * BIG)
    for p in (a, b):
        d.ellipse([(p[0] - 6.5) * BIG, (p[1] - 6.5) * BIG, (p[0] + 6.5) * BIG, (p[1] + 6.5) * BIG], fill=255)
glow = ImageChops.multiply(sign.filter(ImageFilter.GaussianBlur(40)).point(lambda v: min(255, int(v * 1.5))), mask)
body.paste((60, 200, 150), (0, 0), glow)
body.paste((206, 255, 226), (0, 0), sign)
img = Image.new("RGBA", (S, S))
edge = mask.filter(ImageFilter.MaxFilter(41)).filter(ImageFilter.GaussianBlur(4))
img.paste((22, 14, 10, 255), (0, 0), edge)
img.paste(body, (0, 0), mask)
img.resize((SIZE, SIZE), Image.LANCZOS).save(f"{sys.argv[1]}/rune.png")
