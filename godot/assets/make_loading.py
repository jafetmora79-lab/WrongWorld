"""The game's icon and its loading picture.

    python3 assets/make_loading.py <a 1600x900 picture of the title's valley>
"""
import math, pathlib, random, sys
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

HERE = pathlib.Path(__file__).parent
N = 1024
random.seed(4)


def mask(draw):
    m = Image.new("L", (N, N), 0)
    draw(ImageDraw.Draw(m))
    return m


def shaded(m, light, dark, soft=70, shift=(-60, -80)):
    """A shape lit from the upper left, like a moulded thing."""
    inner = ImageChops.offset(m.filter(ImageFilter.GaussianBlur(soft)), *shift)
    out = Image.composite(Image.new("RGB", (N, N), light), Image.new("RGB", (N, N), dark), inner)
    out.putalpha(m.filter(ImageFilter.GaussianBlur(1.5)))
    return out


def dropped(to, piece, by=14, blur=16, strength=0.55):
    shade = Image.new("RGBA", (N, N), (20, 14, 8, 0))
    a = ImageChops.offset(piece.getchannel("A").filter(ImageFilter.GaussianBlur(blur)), 0, by)
    shade.putalpha(a.point(lambda v: int(v * strength)))
    to.alpha_composite(shade)
    to.alpha_composite(piece)


def icon():
    card = mask(lambda d: d.rounded_rectangle((24, 24, N - 24, N - 24), 220, fill=255))
    sky = Image.new("RGB", (1, N))
    for y in range(N):
        f = y / N
        sky.putpixel((0, y), tuple(int(a + (b - a) * f) for a, b in zip((255, 190, 104), (120, 62, 120))))
    art = sky.resize((N, N)).convert("RGBA")
    # a big boulder of a head, chin below the edge
    head = mask(lambda d: (d.rounded_rectangle((190, 250, 834, 1120), 270, fill=255), d.ellipse((130, 520, 290, 740), fill=255), d.ellipse((734, 520, 894, 740), fill=255)))
    dropped(art, shaded(head, (240, 206, 158), (150, 98, 66), 90, (-70, -90)), 0, 40, 0.5)
    # brows, closed eyes, nose, cheeks
    for x in (-1, 1):
        brow = mask(lambda d: d.rounded_rectangle((512 + x * 165 - 125, 500, 512 + x * 165 + 125, 585), 42, fill=255)).rotate(-x * 7, center=(512 + x * 165, 540))
        dropped(art, shaded(brow, (232, 190, 140), (150, 98, 66), 30, (-14, -26)), 16, 14, 0.6)
        lid = Image.new("RGBA", (N, N))
        ImageDraw.Draw(lid).arc((512 + x * 165 - 88, 560, 512 + x * 165 + 88, 690), 18, 162, fill=(74, 40, 28, 255), width=26)
        art.alpha_composite(lid)
        cheek = Image.new("RGBA", (N, N))
        ImageDraw.Draw(cheek).ellipse((512 + x * 235 - 70, 690, 512 + x * 235 + 70, 790), fill=(224, 116, 84, 150))
        art.alpha_composite(cheek.filter(ImageFilter.GaussianBlur(24)))
    nose = mask(lambda d: d.ellipse((407, 600, 617, 800), fill=255))
    dropped(art, shaded(nose, (246, 206, 156), (170, 104, 72), 44, (-26, -36)), 18, 18, 0.55)
    smile = Image.new("RGBA", (N, N))
    ImageDraw.Draw(smile).arc((400, 770, 624, 900), 25, 155, fill=(74, 40, 28, 255), width=22)
    art.alpha_composite(smile)
    # moss for hair, hanging over one brow
    def cushions(d, spots):
        for x, y, r in spots:
            d.ellipse((x - r, y - r, x + r, y + r), fill=255)
    rows = [[(150 + n * 92, 330 - 90 * math.sin(n / 8 * math.pi) + random.uniform(-14, 14), 92) for n in range(9)],
            [(210 + n * 100, 225 - 75 * math.sin(n / 6 * math.pi) + random.uniform(-14, 14), 96) for n in range(7)],
            [(165, 440, 78), (215, 520, 60), (860, 440, 78), (190, 600, 44)]]
    for k, spots in enumerate([rows[2], rows[0], rows[1]]):
        for x, y, r in spots:
            one = mask(lambda d: cushions(d, [(x, y, r)] + [(x + math.cos(a) * r * 0.86, y + math.sin(a) * r * 0.86, r * 0.24) for a in [n * math.tau / 11 + x for n in range(11)]]))
            tint = random.choice([((178, 222, 74), (58, 104, 26)), ((156, 206, 62), (48, 94, 26)), ((196, 226, 86), (70, 112, 28))])
            dropped(art, shaded(one, *tint, 34, (-22, -34)), 10, 12, 0.5)
    # a purple flower of the curse, a gold spark
    for n in range(5):
        a = n * math.tau / 5
        petal = mask(lambda d: d.ellipse((690 + math.cos(a) * 44 - 34, 236 + math.sin(a) * 44 - 34, 690 + math.cos(a) * 44 + 34, 236 + math.sin(a) * 44 + 34), fill=255))
        dropped(art, shaded(petal, (206, 140, 255), (120, 60, 190), 14, (-8, -12)), 6, 8, 0.45)
    dropped(art, shaded(mask(lambda d: d.ellipse((664, 210, 716, 262), fill=255)), (255, 226, 110), (230, 150, 40), 10, (-6, -8)), 4, 6, 0.4)
    art.putalpha(ImageChops.multiply(art.getchannel("A"), card))
    rim = Image.new("RGBA", (N, N))
    d = ImageDraw.Draw(rim)
    d.rounded_rectangle((24, 24, N - 24, N - 24), 220, outline=(92, 54, 22, 255), width=40)
    d.rounded_rectangle((30, 30, N - 30, N - 30), 214, outline=(232, 176, 84, 255), width=22)
    art.alpha_composite(rim)
    return art


def loading(valley):
    im = Image.open(valley).convert("RGB")
    im = ImageEnhance.Color(im).enhance(1.15)
    w, h = im.size
    dark = Image.new("L", (1, h))
    for y in range(h):                     # quiet at the bottom, where the bar is
        dark.putpixel((0, y), int(215 * max(0.0, (y / h - 0.52) / 0.48) ** 1.1 + 70 * max(0.0, 1 - y / h / 0.45)))
    im = Image.composite(Image.new("RGB", (w, h), (18, 14, 20)), im, dark.resize((w, h)))
    logo = Image.open(HERE / "hud" / "logo.png").convert("RGBA")
    im = im.convert("RGBA")
    logo = logo.resize((900, 900 * logo.height // logo.width), Image.LANCZOS)
    glow = Image.new("RGBA", im.size, (18, 14, 20, 0))
    glow.paste((18, 14, 20, 255), ((w - logo.width) // 2, 250), logo.getchannel("A"))
    im.alpha_composite(glow.filter(ImageFilter.GaussianBlur(18)))
    im.alpha_composite(logo, ((w - logo.width) // 2, 250))
    return im.convert("RGB")


if __name__ == "__main__":
    big = icon()
    big.resize((256, 256), Image.LANCZOS).save(HERE / "hud" / "icon.png")
    big.resize((256, 256), Image.LANCZOS).save(HERE / "hud" / "icon.ico", sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    if len(sys.argv) > 1:
        loading(sys.argv[1]).save(HERE / "hud" / "loading.png", optimize=True)
