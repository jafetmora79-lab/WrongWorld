"""Wood, metal and leather for the tools (slice/finish.gd): a pale picture that
tints the colour and a bump map each, all seamless. The grain runs upward.

    uv run --no-project --with numpy --with pillow python assets/make_finishes.py
"""
import pathlib

import numpy as np
from PIL import Image

N = 256
OUT = pathlib.Path(__file__).resolve().parent / "finish"
rng = np.random.default_rng(4)


def noise(across, along):
    """Seamless noise with features about this many pixels wide and long, 0..1."""
    f = np.fft.fft2(rng.standard_normal((N, N)))
    y, x = np.fft.fftfreq(N)[:, None], np.fft.fftfreq(N)[None, :]
    v = np.fft.ifft2(f * np.exp(-((x * across) ** 2 + (y * along) ** 2) * 6)).real
    order = v.argsort(axis=None).argsort().reshape(N, N)
    return order / (N * N - 1)


def save(name, pale, high, strength):
    Image.fromarray((np.clip(pale, 0, 1) * 255).astype("uint8"), "L").save(OUT / f"{name}.png", optimize=True)
    dx = (np.roll(high, -1, 1) - np.roll(high, 1, 1)) * strength
    dy = (np.roll(high, -1, 0) - np.roll(high, 1, 0)) * strength
    n = np.dstack([-dx, dy, np.ones_like(dx)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255).astype("uint8"), "RGB").save(OUT / f"{name}_bump.png", optimize=True)


OUT.mkdir(exist_ok=True)
rings = 0.5 + 0.5 * np.sin(noise(60, 330) * 30 + noise(12, 110) * 1.4)
pores = np.clip((noise(3, 34) - 0.86) / 0.14, 0, 1)
save("wood", 0.98 - 0.20 * rings ** 2 - 0.16 * pores - 0.12 * noise(70, 90), -0.5 * pores - 0.12 * rings, 0.9)
hairs = noise(2.2, 150)
save("metal", 1.0 - 0.10 * hairs - 0.10 * noise(80, 80), hairs * 0.35 + noise(26, 26) * 0.5, 0.5)
swirl = noise(44, 60)
save("crystal", 0.35 + 0.65 * np.abs(np.sin(swirl * 9)) ** 3, swirl, 0.6)
cells = noise(6, 6)
save("leather", 0.98 - 0.22 * np.clip(0.55 - cells, 0, 1) - 0.22 * noise(60, 60), np.minimum(cells, 0.6), 2.0)
# plain weave: threads over and under each other
y, x = np.mgrid[0:N, 0:N] * (np.pi * 16 / N)
over = np.sign(np.sin(x) * np.sin(y))
thread = np.where(over > 0, np.abs(np.sin(y)) ** 0.7 * (0.75 + 0.25 * np.abs(np.sin(x))), np.abs(np.sin(x)) ** 0.7 * (0.75 + 0.25 * np.abs(np.sin(y))))
save("weave", 0.66 + 0.34 * thread - 0.10 * noise(5, 5), thread, 1.2)
