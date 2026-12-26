"""The sounds of the opening film: weather, birds, a village, a snore.

    python3 assets/make_film.py        (needs numpy and ffmpeg)  -> assets/film/*.ogg

The first five run round and round without a seam; the rest are heard once.
"""
import pathlib, subprocess, wave
import numpy as np
from make_voices import SR, TAU, band, ear

OUT = pathlib.Path(__file__).parent / "film"
rng = np.random.default_rng(11)


def noise(seconds):
    return rng.standard_normal(int(seconds * SR))


def clock(seconds):
    return np.arange(int(seconds * SR)) / SR


def lay(into, what, at, loud=1.0):
    """Adds a sound at a moment; past the end it goes on at the beginning, so a loop stays a loop."""
    i = (int(at * SR) + np.arange(len(what))) % len(into)
    np.add.at(into, i, what * loud)


def slow(seconds, bumps):
    """Something that swells and sinks a few times, and ends as it began."""
    t = clock(seconds) / seconds * TAU
    y = sum(rng.uniform(0.4, 1.0) * np.sin(t * k + rng.uniform(0, TAU)) for k in range(1, bumps + 1))
    return (y - y.min()) / (y.max() - y.min())


def keep(name, x, loud, top=7000, loop=False):
    x = band(x, 40, top, 1)
    if not loop:
        edge = int(0.01 * SR)
        x[:edge] *= np.linspace(0, 1, edge)
        x[-edge * 6:] *= np.linspace(1, 0, edge * 6)
    x = np.tanh(x * loud / ear(x) / 0.6) * 0.6
    raw = OUT / (name + ".wav")
    with wave.open(str(raw), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes((x * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(raw), "-c:a", "libvorbis", "-q:a", "2", str(OUT / (name + ".ogg"))], check=True)
    raw.unlink()
    print("%-9s %5.2f s  peak %.2f  %d KB" % (name, len(x) / SR, np.abs(x).max(), (OUT / (name + ".ogg")).stat().st_size // 1024))


def chirp(kind):
    """One phrase of a small bird."""
    out = np.zeros(int(1.3 * SR))
    at, base = 0.0, rng.uniform(2300, 3900)
    for n in range(rng.integers(2, 6)):
        long = [0.07, 0.16, 0.05][kind] * rng.uniform(0.8, 1.3)
        t = clock(long)
        f = t / long
        bend = [0.35 * f, -0.25 * f + 0.1 * np.sin(f * TAU * 2), 0.18 * np.sin(f * np.pi)][kind]
        hz = base * (1.0 + bend) * [1.0, 0.8, 1.15][kind]
        note = np.sin(np.cumsum(hz) / SR * TAU) * np.sin(np.pi * f) ** 1.4
        lay(out, note, at, rng.uniform(0.6, 1.0))
        at += long + rng.uniform(0.03, 0.09)
    return out


def birds():
    x = np.zeros(int(14 * SR))
    for n in range(17):
        far = rng.uniform(0.15, 1.0)
        lay(x, chirp(n % 3), n * 14 / 17 + rng.uniform(-0.3, 0.3), far ** 1.5)
        if n % 4 == 0:                                  # and one answers
            lay(x, chirp(n % 3), n * 14 / 17 + 0.9, far * 0.3)
    keep("birds", x + band(noise(14), 300, 1500) * 0.012, 0.045, loop=True)


def wind():
    x = band(noise(12), 120, 500) * (0.35 + 0.65 * slow(12, 4)) + band(noise(12), 500, 1300) * 0.35 * slow(12, 5) ** 2
    keep("wind", x, 0.045, 2500, loop=True)


def village():
    """Far off: a hammer on an anvil, hens, a door, somebody at the well."""
    x = band(noise(13), 200, 900) * 0.02
    for at in (0.8, 1.35, 1.9, 6.2, 6.75, 7.3, 7.85):
        t = clock(0.5)
        ring = sum(a * np.sin(TAU * hz * t) * np.exp(-t * d) for hz, a, d in ((1240, 1, 9), (2170, 0.6, 14), (3480, 0.3, 22)))
        lay(x, ring, at + rng.uniform(-0.02, 0.02), 0.35)
    for at in (3.1, 3.4, 3.62, 3.8, 4.25, 9.6, 9.85, 10.05, 10.6):
        long = rng.uniform(0.08, 0.2)
        t = clock(long)
        hz = rng.uniform(420, 560) * (1 + 0.35 * np.sin(np.pi * t / long))
        cluck = sum(np.sin(np.cumsum(hz * k) / SR * TAU) / k for k in range(1, 7)) * np.sin(np.pi * t / long) ** 0.7
        lay(x, band(cluck, 600, 2400), at, 0.28)
    for at in (5.2, 11.6):
        t = clock(0.22)
        lay(x, band(rng.standard_normal(len(t)), 150, 600) * np.exp(-t * 28), at, 0.6)
    keep("village", x, 0.03, 4000, loop=True)


def crickets():
    x = band(noise(9), 200, 700) * 0.05
    for hz, rate, loud, off in ((3900, 3, 0.5, 0.0), (4350, 2, 0.35, 0.21), (3600, 4, 0.2, 0.4)):
        for n in range(int(9 * rate / 2)):
            t = clock(0.30)
            trill = np.sin(TAU * hz * t) * (0.5 + 0.5 * np.sin(TAU * 38 * t)) ** 2 * np.sin(np.pi * t / 0.30)
            lay(x, trill, off + n * 2 / rate, loud)
    for at in (2.3, 2.85):                               # an owl
        t = clock(0.5)
        lay(x, np.sin(TAU * (395 - 20 * t) * t) * np.sin(np.pi * t / 0.5) ** 1.5, at, 0.5)
    keep("crickets", x, 0.03, 5500, loop=True)


def rain():
    x = band(noise(8), 900, 5000) * (0.8 + 0.2 * slow(8, 3)) + band(noise(8), 150, 500) * 0.25
    for n in range(230):
        t = clock(0.03)
        lay(x, np.sin(TAU * rng.uniform(900, 2600) * t) * np.exp(-t * 160), rng.uniform(0, 8), rng.uniform(0.5, 2.2))
    keep("rain", x, 0.05, 6000, loop=True)


def snore():
    """In, with the whole chest rattling, a stop, and out through the beard."""
    long = 6.0
    t = clock(long)
    x = np.zeros(len(t))
    f = np.clip(t / 2.7, 0, 1)
    flutter = 19 + 7 * f + 1.5 * np.sin(t * 5)
    beat = (0.5 + 0.5 * np.sin(np.cumsum(flutter) / SR * TAU)) ** 3
    rasp = band(rng.standard_normal(len(t)), 110, 620) + 0.8 * np.sin(np.cumsum(58 + 16 * f) / SR * TAU) + 0.35 * band(rng.standard_normal(len(t)), 700, 1500)
    x += rasp * (0.18 + 0.82 * beat) * np.sin(np.pi * f) ** 0.8 * (0.5 + 0.7 * f) * (t < 2.7)
    g = np.clip((t - 3.15) / 2.7, 0, 1)
    out = band(rng.standard_normal(len(t)), 160, 900) + 0.5 * np.sin(np.cumsum(330 - 150 * g) / SR * TAU) * (0.4 + 0.6 * np.sin(TAU * 11 * t) ** 2)
    x += out * 0.42 * np.sin(np.pi * g ** 0.55) * (g > 0)
    keep("snore", x, 0.11, 2400)


def flock():
    """Birds going up out of the trees all at once."""
    x = np.zeros(int(3.0 * SR))
    for n in range(60):
        t = clock(0.05)
        at = 0.05 + rng.gamma(2.0, 0.35)
        if at < 2.9:
            lay(x, band(rng.standard_normal(len(t)), 500, 2600) * np.sin(np.pi * t / 0.05), at, rng.uniform(0.3, 1.0) * np.exp(-at * 0.6))
    for n in range(7):
        lay(x, chirp(2), 0.1 + n * 0.2, 0.25 * np.exp(-n * 0.2))
    x[-1000:] *= 0
    keep("flock", x, 0.06, 6000)


def paper():
    x = np.zeros(int(0.9 * SR))
    for n in range(26):
        t = clock(rng.uniform(0.01, 0.05))
        lay(x, band(rng.standard_normal(len(t)), 1200, 5500) * np.exp(-t * 60), rng.uniform(0.0, 0.7) ** 1.3, rng.uniform(0.2, 1.0))
    keep("paper", x, 0.055, 6000)


def tea():
    """A cup set down on its saucer."""
    x = np.zeros(int(1.3 * SR))
    for at, loud in ((0.0, 1.0), (0.09, 0.45), (0.15, 0.22), (0.19, 0.1)):
        t = clock(0.9)
        lay(x[:], sum(a * np.sin(TAU * hz * t) * np.exp(-t * d) for hz, a, d in ((2310, 1, 11), (3870, 0.6, 16), (5490, 0.25, 26)))[: len(x) - int(at * SR)], at, loud)
    keep("tea", x, 0.05, 6500)


def curse():
    """The moss taking hold: stone ticking, something creeping, and a low wrong chord."""
    long = 6.5
    t = clock(long)
    swell = np.sin(np.pi * np.clip(t / long, 0, 1)) ** 0.8
    chord = sum(np.sin(TAU * hz * t + 1.5 * np.sin(TAU * r * t)) for hz, r in ((73.4, 0.3), (87.3, 0.41), (110.6, 0.23), (155.5, 0.37)))
    x = chord * 0.5 * swell + band(rng.standard_normal(len(t)), 400, 1500) * 0.12 * swell
    for n in range(150):
        c = clock(0.02)
        at = rng.uniform(0.2, long - 0.4)
        lay(x, band(rng.standard_normal(len(c)), 700, 3500) * np.exp(-c * 260), at, rng.uniform(0.3, 1.4) * np.sin(np.pi * at / long))
    keep("curse", x, 0.07, 4500)


def fall():
    """A hill going over: stone grinding on stone, louder and louder, for as long as he falls (3.7 s)."""
    long = 3.9
    t = clock(long)
    up = 0.10 * np.clip(t / 2.6, 0, 1) + 0.90 * np.clip((t - 2.5) / 1.1, 0, 1) ** 1.4        # the teller has his last word first
    n = rng.standard_normal(len(t))
    grind = band(n, 45, 160) * 1.5 + band(n, 160, 480) * (0.7 + 0.3 * np.sin(TAU * 11 * t + 2 * np.sin(TAU * 1.3 * t)))
    groan = sum(np.sin(TAU * (hz * t - hz * 0.035 * t * t)) for hz in (62.0, 93.5, 139.0)) * 0.35
    x = (grind + groan * grind.std()) * (0.16 + 0.84 * up) * np.clip(t / 0.5, 0, 1) * (1 - np.clip((t - 3.62) / 0.28, 0, 1))
    for k in range(70):                                  # pieces of him cracking off
        c = clock(0.09)
        at = 0.3 + 3.2 * rng.uniform(0, 1) ** 0.6
        lay(x, band(rng.standard_normal(len(c)), 250, 1500) * np.exp(-c * rng.uniform(45, 110)), at, x.std() * rng.uniform(1.0, 4.0) * (0.08 + 0.9 * max(at - 2.4, 0) / 1.1))
    keep("fall", x, 0.10, 420)


def hit():
    """So many tons of stone meet the ground: a deep blow, the earth rolling, then pebbles."""
    t = clock(3.6)
    n = rng.standard_normal(len(t))
    x = np.sin(TAU * (44 * t + 3.2 * (1 - np.exp(-t * 14)))) * np.exp(-t * 3.4) * 2.2
    x += np.sin(TAU * (88 * t + 5.0 * (1 - np.exp(-t * 18)))) * np.exp(-t * 5.5) * 1.5
    x += band(n, 120, 700) / band(n, 120, 700).std() * np.exp(-t * 9) * 0.9
    roll = band(rng.standard_normal(len(t)), 50, 260)
    x += roll / roll.std() * np.exp(-t * 1.7) * 0.45 * (0.7 + 0.3 * np.sin(TAU * 7 * t))
    for k in range(60):
        c = clock(0.05)
        at = 0.15 + rng.exponential(0.8)
        if at < 3.3:
            lay(x, band(rng.standard_normal(len(c)), 500, 2400) * np.exp(-c * 120), at, rng.uniform(0.15, 0.7) * np.exp(-at * 0.8))
    keep("hit", x, 0.15, 3000)


if __name__ == "__main__":
    import sys
    every = (birds, wind, village, crickets, rain, snore, flock, paper, tea, curse, fall, hit)
    for one in [e for e in every if not sys.argv[1:] or e.__name__ in sys.argv[1:]]:
        one()
