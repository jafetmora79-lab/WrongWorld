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
    if len(sys.argv) > 1:
        loading(sys.argv[1]).save(HERE / "hud" / "loading.png", optimize=True)
