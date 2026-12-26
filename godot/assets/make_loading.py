"""The game's icon and its loading picture.

    python3 assets/make_loading.py assets/pictures_src/portrait_loading.jpg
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


def loading(portrait):
    """Him, half cleaned, waving at sunrise; the name over his chest; quiet at the bottom for the bar."""
    im = Image.open(portrait).convert("RGB")
    im = ImageEnhance.Contrast(ImageEnhance.Color(im).enhance(1.22)).enhance(1.06)
    w, h = im.size
    dark = Image.new("L", (w, h))
    px = dark.load()
    for y in range(h):
        low = 225 * max(0.0, (y / h - 0.66) / 0.34) ** 1.2
        for x in range(w):
            side = 60 * max(0.0, abs(x / w - 0.5) * 2 - 0.45) ** 1.6
            px[x, y] = int(min(low + side, 235))
    im = Image.composite(Image.new("RGB", (w, h), (24, 14, 26)), im, dark).convert("RGBA")
    logo = Image.open(HERE / "hud" / "logo.png").convert("RGBA")
    logo = logo.resize((900, 900 * logo.height // logo.width), Image.LANCZOS)
    at = ((w - logo.width) // 2, int(h * 0.57))
    glow = Image.new("RGBA", im.size, (24, 14, 26, 0))
    glow.paste((24, 14, 26, 255), at, logo.getchannel("A"))
    soft = glow.filter(ImageFilter.GaussianBlur(16))
    im.alpha_composite(soft)
    im.alpha_composite(soft)
    im.alpha_composite(logo, at)
    return im.convert("RGB")


if __name__ == "__main__":
    if len(sys.argv) > 1:
        loading(sys.argv[1]).save(HERE / "hud" / "loading.png", optimize=True)
