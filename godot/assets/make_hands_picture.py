"""assets/icons/hands.png from a picture of the player's arms taken in the game.
    python3 assets/make_hands_picture.py <picture.png>
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

im = Image.open(sys.argv[1]).convert("RGBA").resize((900, 900))
one = im.crop((0, 270, 330, 640))
n = 640
whole = Image.new("RGBA", (n, n))
left = one.rotate(-14, Image.BICUBIC, expand=True).resize((330, 366), Image.LANCZOS)
right = left.transpose(Image.FLIP_LEFT_RIGHT)


def ringed(img, wide=7):
    d = np.asarray(img).astype(float) / 255
    c, a = d[..., :3], d[..., 3]
    line = np.clip(wide - nd.distance_transform_edt(a < 0.5), 0, 1)
    out_a = np.maximum(a, line)
    c = np.clip((c - 0.5) * 1.06 + 0.5, 0, 1)
    out = (c * a[..., None] + np.array([0.085, 0.05, 0.03]) * (out_a - a)[..., None]) / np.maximum(out_a, 1e-6)[..., None]
    return Image.fromarray((np.dstack([out, out_a]) * 255 + 0.5).astype(np.uint8), "RGBA")


def fitted(img):
    pad = Image.new("RGBA", (img.width + 20, img.height + 20))
    pad.paste(img, (10, 10))
    return ringed(pad)


a, b = fitted(left), fitted(right)
whole.alpha_composite(b, (150, 10))
whole.alpha_composite(a, (20, 70))
box = whole.getchannel("A").getbbox()
cut = whole.crop(box)
side = max(cut.size)
out = Image.new("RGBA", (side, side))
out.paste(cut, ((side - cut.width) // 2, (side - cut.height) // 2))
out.convert("RGBa").resize((224, 224), Image.LANCZOS).convert("RGBA").save("assets/icons/hands.png", optimize=True)
