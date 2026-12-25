"""The game's icon: the sleeping giant himself, his face half dug out of the moss.
icon/face.png is a picture of him from the game, on plain blue."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).parent
SIZE = 1024
face = Image.open(HERE / "icon" / "face.png").convert("RGB")
w, h = face.size
side = int(w * 0.50)
left, top = int(w * 0.5) - side // 2, int(h * 0.09)
face = face.crop((left, top, left + side, top + side)).resize((SIZE, SIZE), Image.LANCZOS)
a = np.asarray(face).astype(float) / 255
blue = np.clip((a[..., 2] - np.maximum(a[..., 0], a[..., 1])) * 1.6, 0, 1)
a[..., 2] = np.minimum(a[..., 2], np.maximum(a[..., 0], a[..., 1]))
green = np.clip((a[..., 1] - a[..., 0]) * 6, 0, 1)[..., None]      # the moss, fresh enough to read when tiny
dark = 1 - np.clip(a.max(axis=2) / 0.30, 0, 1)[..., None]
a = a ** 0.80
a = a * (1 - 0.45 * green) + 0.45 * green * np.array([0.52, 0.86, 0.22]) * (0.35 + a.max(axis=2, keepdims=True))
a = a + dark * np.array([0.05, 0.13, 0.03])
him = Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8"))
solid = Image.fromarray(((1 - blue) * 255).astype("uint8")).filter(ImageFilter.MinFilter(3))

y, x = np.mgrid[0:SIZE, 0:SIZE] / SIZE
glow = np.exp(-(((x - 0.5) / 0.55) ** 2 + ((y - 0.42) / 0.45) ** 2))[..., None]
sky = np.array([0.20, 0.52, 0.86]) * (1 - glow) + np.array([1.0, 0.90, 0.58]) * glow
out = Image.fromarray((np.clip(sky, 0, 1) * 255).astype("uint8"))
out.paste(him, (0, 0), solid)

cut = Image.new("L", (SIZE, SIZE), 0)
ImageDraw.Draw(cut).rounded_rectangle((16, 16, SIZE - 17, SIZE - 17), 210, fill=255)
icon = Image.new("RGBA", (SIZE, SIZE))
icon.paste(out, (0, 0), cut)
pen = ImageDraw.Draw(icon)
pen.rounded_rectangle((16, 16, SIZE - 17, SIZE - 17), 210, outline=(74, 42, 20), width=44)
pen.rounded_rectangle((26, 26, SIZE - 27, SIZE - 27), 200, outline=(242, 184, 72), width=26)
icon.resize((256, 256), Image.LANCZOS).save(HERE / "hud" / "icon.png")
icon.save(HERE / "hud" / "icon.ico", sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
