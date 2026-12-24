"""Shop pictures for what you buy for your pixies: the pixie's own picture with
mittens or a rush of wind beside it, and a gold pip for each step.
    python3 -I assets/make_pixie_icons.py assets/icons"""
import sys
from PIL import Image, ImageDraw, ImageFilter

D = sys.argv[1]
SIZE, BIG = 224, 4
INK = (22, 14, 10, 255)


def outlined(layer, width=5):
    edge = layer.getchannel("A").filter(ImageFilter.MaxFilter(width * 2 + 1)).filter(ImageFilter.GaussianBlur(1))
    out = Image.new("RGBA", layer.size)
    out.paste(Image.new("RGBA", layer.size, INK), (0, 0), edge)
    return Image.alpha_composite(out, layer)


def pips(img, n):
    layer = Image.new("RGBA", (SIZE * BIG,) * 2)
    d = ImageDraw.Draw(layer)
    for k in range(n):
        x, y, r = (34 + k * 27) * BIG, 196 * BIG, 9 * BIG
        d.ellipse((x - r, y - r, x + r, y + r), fill=(240, 190, 70, 255))
        d.ellipse((x - r * 0.5, y - r * 0.6, x + r * 0.1, y), fill=(255, 235, 170, 255))
    return Image.alpha_composite(img, outlined(layer.resize((SIZE, SIZE), Image.LANCZOS), 3))


pixie = Image.open(f"{D}/pixie.png").convert("RGBA")
gloves = Image.open(f"{D}/gloves.png").convert("RGBA")
for n in range(1, 6):
    img = Image.new("RGBA", (SIZE, SIZE))
    small = pixie.resize((176, 176), Image.LANCZOS)
    img.alpha_composite(small, (0, 0))
    mitts = gloves.resize((134, 134), Image.LANCZOS)
    img.alpha_composite(mitts, (92, 92))
    pips(img, n).save(f"{D}/mitts{n}.png")
for n in (1, 2, 3):
    layer = Image.new("RGBA", (SIZE * BIG,) * 2)
    d = ImageDraw.Draw(layer)
    for k in range(2 + n):
        y = (88 + k * 30) * BIG
        x0, x1 = (12 + (k % 2) * 22) * BIG, (96 + (k % 2) * 12) * BIG
        d.polygon([(x0, y), (x1, y - 7 * BIG), (x1, y + 7 * BIG)], fill=(255, 224, 120, 255))
    img = outlined(layer.resize((SIZE, SIZE), Image.LANCZOS), 4)
    img.alpha_composite(pixie.resize((184, 184), Image.LANCZOS), (40, 4))
    pips(img, n).save(f"{D}/wings{n}.png")
