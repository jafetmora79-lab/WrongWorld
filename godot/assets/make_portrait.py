"""The picture of him that hangs in the cottage: how he was before, in oils.
pictures_src/portrait.png is a picture of him from the game, on plain blue."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).parent
W, H = 940, 600
rng = np.random.default_rng(3)
him = Image.open(HERE / "pictures_src" / "portrait.png").convert("RGB")
him = him.crop((100, 28, 700, 411)).resize((W, H), Image.LANCZOS)
a = np.asarray(him).astype(float) / 255
blue = (a[..., 2] > 0.45) & (a[..., 2] > a[..., 0] * 1.25)
solid = Image.fromarray(((~blue) * 255).astype("uint8")).filter(ImageFilter.MedianFilter(9))
ImageDraw.Draw(solid).rectangle((0, 0, W, 48), fill=0)
for x0 in (90, 715):
    ImageDraw.Draw(solid).rectangle((x0, 0, x0 + 145, 258), fill=0)
red = (a[..., 0] > a[..., 1] * 2.2)[..., None]
a = np.where(red, a.mean(axis=2, keepdims=True) * np.array([1.2, 1.0, 0.75]), a)
him = Image.fromarray((np.clip(a ** 0.85 * np.array([1.0, 0.97, 0.88]), 0, 1) * 255).astype("uint8"))

y, x = np.mgrid[0:H, 0:W] / H
sun = np.exp(-(((x - 1.12) / 0.55) ** 2 + ((y - 0.30) / 0.35) ** 2))[..., None]
sky = np.array([0.36, 0.60, 0.78]) * (1 - y[..., None]) + np.array([0.93, 0.80, 0.62]) * y[..., None]
back = Image.fromarray((np.clip(sky * (1 - sun) + np.array([1.0, 0.93, 0.70]) * sun, 0, 1) * 255).astype("uint8"))
draw = ImageDraw.Draw(back)
for cx, cy, r in [(170, 100, 44), (225, 88, 56), (285, 104, 40), (690, 66, 34), (735, 58, 44), (785, 70, 32)]:
    draw.ellipse((cx - r * 1.5, cy - r * 0.6, cx + r * 1.5, cy + r * 0.6), fill=(250, 240, 222))
for base, tint, tops in [(430, (128, 150, 176), [(40, 215), (190, 290), (720, 260), (880, 190)]), (520, (96, 124, 142), [(110, 340), (300, 380), (640, 390), (820, 320)])]:
    for cx, top in tops:
        draw.polygon([(cx - 190, base), (cx, top), (cx + 190, base)], fill=tint)
        draw.polygon([(cx, top), (cx + 190, base), (cx + 40, base)], fill=tuple(int(c * 0.82) for c in tint))
        draw.polygon([(cx - 42, top + 52), (cx, top), (cx + 46, top + 56), (cx + 16, top + 40), (cx - 8, top + 62)], fill=(246, 244, 238))
draw.rectangle((0, 430, W, H), fill=(116, 146, 70))
for _ in range(700):
    px, py = rng.integers(0, W), rng.integers(432, H)
    draw.ellipse((px, py, px + 16, py + 7), fill=tuple(int(c) for c in np.array([112, 148, 66]) * rng.uniform(0.75, 1.3)))
back.paste(him, (0, 0), solid.filter(ImageFilter.GaussianBlur(1.2)))

# strokes: large ones first, then small ones where there is something to see
src = np.asarray(back.filter(ImageFilter.GaussianBlur(2))).astype(float)
grey = src.mean(axis=2)
gy, gx = np.gradient(np.asarray(Image.fromarray(grey.astype("uint8")).filter(ImageFilter.GaussianBlur(5))).astype(float))
out = back.filter(ImageFilter.ModeFilter(13)).convert("RGB")
draw = ImageDraw.Draw(out)
for size, count in [(17, 5200), (10, 12000), (6, 22000)]:
    px, py = rng.integers(0, W, count), rng.integers(0, H, count)
    for i, j in zip(px, py):
        edge = np.hypot(gx[j, i], gy[j, i])
        if size > 8 and edge > 7 or size <= 6 and edge < 1.2:
            continue
        way = np.arctan2(gy[j, i], gx[j, i]) + np.pi / 2 + rng.normal(0, 0.25) if edge > 0.5 else rng.normal(0.2, 0.4)
        dx, dy = np.cos(way) * size * 1.3, np.sin(way) * size * 1.3
        colour = tuple(int(c) for c in np.clip(src[j, i] * rng.uniform(0.92, 1.08) + rng.normal(0, 5, 3), 0, 255))
        draw.line((i - dx, j - dy, i + dx, j + dy), fill=colour, width=max(size // 2, 2))
b = np.asarray(out.filter(ImageFilter.GaussianBlur(0.6))).astype(float)
v = 1 - 0.34 * np.clip(np.hypot((x - W / H / 2) / 0.95, (y - 0.5) / 0.66) - 0.45, 0, 1)[..., None]
Image.fromarray(np.clip(b * v * np.array([1.0, 0.965, 0.87]), 0, 255).astype("uint8")).save(HERE / "finish" / "portrait.jpg", quality=88)
