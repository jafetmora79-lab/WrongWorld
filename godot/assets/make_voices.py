"""The voice of every tool, made from nothing but noise and a few tones.

    python3 assets/make_voices.py        (needs numpy)  -> assets/voices/*.wav

What runs on is made on a circle and then swells and fades, and scripts/hum.gd lays each
copy over the middle of the one before: so nothing depends on a player looping without a
hitch, which browsers do not. All are set equally loud to the ear
(A-weighted), and rounded off at the top: they are heard for hours.
"""
import pathlib, wave
import numpy as np

OUT = pathlib.Path(__file__).parent / "voices"
SR = 32000
rng = np.random.default_rng(7)
TAU = 2 * np.pi
LOOPS = ["rotary", "rotary2", "grit", "vacuum", "cyclone", "gobble", "sprayer", "sprayer2", "star_sprayer", "splash"]


def noise(seconds):
    return rng.standard_normal(int(seconds * SR))


def band(x, low, high, steep=2):
    """Keeps what lies between two pitches. Works on a circle, so a loop stays a loop."""
    f = np.fft.rfftfreq(len(x), 1 / SR) + 1e-6
    shape = 1 / np.sqrt(1 + (low / f) ** (2 * steep)) / np.sqrt(1 + (f / high) ** (2 * steep))
    y = np.fft.irfft(np.fft.rfft(x) * shape, len(x))
    return y / (np.sqrt(np.mean(y ** 2)) + 1e-9)


def ear(x):
    """How loud it is to the ear: A-weighted, over the parts where there is something to hear."""
    f = np.fft.rfftfreq(len(x), 1 / SR) + 1e-6
    a = 12194 ** 2 * f ** 4 / ((f ** 2 + 20.6 ** 2) * np.sqrt((f ** 2 + 107.7 ** 2) * (f ** 2 + 737.9 ** 2)) * (f ** 2 + 12194 ** 2)) * 1.2589
    y = np.fft.irfft(np.fft.rfft(x) * a, len(x)) ** 2
    y = np.sort(y)[len(y) // 3:]
    return np.sqrt(np.mean(y))


def keep(name, x, loud, top=6000):
    x = band(x, 45, top, 1)
    if name not in LOOPS:                        # begins and ends in silence
        edge = int(0.004 * SR)
        x[:edge] *= np.linspace(0, 1, edge)
        x[-edge * 4:] *= np.linspace(1, 0, edge * 4)
    x = x * loud / ear(x)
    if name in LOOPS:
        x = x * np.sin(np.pi * np.arange(len(x)) / len(x)) ** 1.5
    x = np.tanh(x / 0.45) * 0.45
    with wave.open(str(OUT / (name + ".wav")), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes((x * 32767).astype("<i2").tobytes())
    print("%-18s %.2f s  ear %.3f  peak %.2f" % (name, len(x) / SR, ear(x), np.abs(x).max()))


def t_of(x):
    return np.arange(len(x)) / SR


def swell(n, rise, fall, power=1.0):
    """Up over `rise` of the way, down over `fall`."""
    t = np.linspace(0, 1, n)
    return (np.clip(t / rise, 0, 1) * np.clip((1 - t) / fall, 0, 1)) ** power


def wander(seconds, slow, seed_wide=1.0):
    """A slow, seamless wobble round 0."""
    return band(noise(seconds), 0.3, slow) * seed_wide


def grains(seconds, many, low, high, length, where=None, circle=False):
    """Many tiny ticks: bristles, grit, drops."""
    n = int(seconds * SR)
    out = np.zeros(n + int(length * SR * 4) + 1)
    for _ in range(many):
        at = rng.random() if where is None else where()
        k = int(at * n)
        m = int(length * SR * rng.uniform(1.5, 4))
        t = np.arange(m) / SR
        hz = np.exp(rng.uniform(np.log(low), np.log(high)))
        out[k:k + m] += np.sin(TAU * hz * t + rng.uniform(0, TAU)) * np.exp(-t / length) * rng.uniform(0.2, 1.0) ** 2
    if circle:
        out[:len(out) - n] += out[n:]
    return out[:n] / (np.sqrt(np.mean(out[:n] ** 2)) + 1e-9)


def tone(seconds, hz, parts, wobble=0.0, rate=5.0):
    """A loop holds whole turns only, so it closes on itself."""
    t = np.arange(int(seconds * SR)) / SR
    whole = lambda f: round(f * seconds / 2) / seconds * 2      # the same after half of it: copies lie half a length apart
    out = np.zeros(len(t))
    for k, a in parts:
        out += a * np.sin(TAU * whole(hz * k) * t + wobble * np.sin(TAU * whole(rate) * t + k))
    return out


# ---------- brushes ----------

def brushes():
    """Stiff bristles over stone: shh one way, shuh the other."""
    for way, low, high in (("out", 750, 3600), ("back", 520, 2600)):
        for n in range(3):
            long = 0.235 + 0.012 * n
            m = int(long * SR)
            hill = swell(m, 0.30, 0.55, 1.1)
            mid = lambda: np.clip(rng.normal(0.42, 0.2), 0, 0.95)
            x = band(noise(long), low, high)[:m] * (1 + 0.35 * band(noise(long), 20, 90))
            x = x * hill + 0.75 * grains(long, 150, low * 1.2, high * 1.25, 0.0016, mid) * hill ** 0.5
            x += 0.30 * band(noise(long), 140, 380) * swell(m, 0.12, 0.8, 1.5)      # the body of it
            keep("brush_%s%d" % (way, n), x, 0.062, 5200)


def rotary():
    """A small motor turning a round brush; the magic one sings a fifth over it."""
    long = 2.0
    t = np.arange(int(long * SR)) / SR
    beat = 1 + 0.35 * np.sin(TAU * 17 * t) + 0.15 * np.sin(TAU * 34 * t)
    x = 0.55 * band(noise(long), 650, 2600) * beat
    x += tone(long, 96, [(1, 1.0), (2, 0.65), (3, 0.42), (4, 0.22), (6, 0.12)], 0.25, 8.5) * 0.75
    keep("rotary", x, 0.030, 3200)
    beat = 1 + 0.30 * np.sin(TAU * 23 * t)
    x = 0.42 * band(noise(long), 800, 3000) * beat
    x += tone(long, 131, [(1, 0.8), (2, 0.5), (3, 0.3)], 0.2, 11) * 0.6
    x += tone(long, 392, [(1, 0.30), (1.5, 0.24), (2.0, 0.12), (3.0, 0.05)], 0.5, 5.5) * 0.9
    keep("rotary2", x, 0.030, 3600)
    x = grains(long, 1700, 500, 2600, 0.0026, circle=True) + 0.5 * band(noise(long), 300, 1300) * (1 + 0.4 * np.sin(TAU * 17 * t))
    keep("grit", x, 0.030, 3800)                 # moss coming off under it


# ---------- scrapers ----------

def scrapers():
    """A thin steel blade drawn over rock. The grain of the stone shakes the blade, and what you
    hear is the blade: many pitches at once, none of them a note, all quickly damped by the hand
    that holds it. Little above 4 kHz, no buzz and no ring at the end: it is heard for hours."""
    for name, long, low, count in (("scraper", 0.34, 620, 6), ("wide", 0.44, 430, 6), ("runed", 0.58, 320, 4)):
        for n in range(count):
            m = int(long * SR)
            t = np.arange(m) / SR
            f = t / long
            speed = 0.45 + 0.55 * np.sin(np.pi * np.clip(f * 1.05, 0, 1)) ** 0.8        # the hand draws, and eases off
            rock = band(noise(long), 150, 5000) * (0.62 + 0.38 * np.clip(1 + 0.6 * band(noise(long), 5, 38), 0, 2))
            grit = grains(long, int(230 * long / 0.34), 700, 2600, 0.0011)
            shake = np.fft.rfft((rock + 0.55 * grit) * speed)
            hz = np.fft.rfftfreq(m, 1 / SR)
            blade = np.zeros(len(hz))
            for k, much in ((1.0, 1.0), (1.63, 0.95), (2.41, 0.72), (3.27, 0.62), (4.35, 0.46), (5.6, 0.28)):
                at = low * k * (1 + 0.035 * rng.standard_normal())
                blade += much / np.sqrt(1 + ((hz - at) / (at * 0.075)) ** 2)            # broad: steel under a hand
            x = np.fft.irfft(shake * blade, m)
            x = x / np.sqrt(np.mean(x ** 2)) + 0.30 * band(noise(long), 260, 1100) * speed      # and the stone under it
            x *= swell(m, 0.16, 0.5, 1.2)
            x += 0.30 * band(noise(long), 100, 340) * np.exp(-t * 22)                   # it is laid on, not dropped
            if name == "runed":                  # and the runes answer
                x += 0.36 * sum(np.sin(TAU * h * t + k) * a for k, (h, a) in enumerate(((294, 1), (440, 0.7), (587, 0.35)))) * swell(m, 0.55, 0.45, 1.3)
            keep("%s%d" % (name, n), x, 0.034, 3900)
    for n in range(3):                           # a wet curl of moss thrown off the blade
        long = 0.17
        m = int(long * SR); t = np.arange(m) / SR
        x = band(noise(long), 220, 1300) * swell(m, 0.08, 0.85, 1.6) + 1.1 * np.sin(TAU * (210 - 500 * t) * t) * np.exp(-t * 24)
        keep("fling%d" % n, x, 0.030, 2200)


# ---------- hands ----------

def hands():
    """Leather closing on a big damp handful, and roots letting go."""
    for n in range(4):
        long = 0.27
        m = int(long * SR); t = np.arange(m) / SR
        creak = np.sin(TAU * np.cumsum(170 + 60 * np.sin(TAU * 3 * t + n) + 20 * band(noise(long), 5, 40)) / SR)
        x = 0.16 * np.sign(creak) * swell(m, 0.15, 0.5, 2) * (t < 0.12)
        x += band(noise(long), 260, 1150) * swell(m, 0.35, 0.6, 1.4)
        roots = lambda: np.clip(rng.normal(0.45, 0.13), 0, 0.9)
        x += 0.5 * grains(long, 16, 350, 1500, 0.004, roots)
        x += 0.5 * np.sin(TAU * 92 * t) * swell(m, 0.4, 0.5, 2)
        keep("gloves%d" % n, x, 0.028, 1700)


# ---------- wind and water ----------

def suction():
    long = 2.4
    t = np.arange(int(long * SR)) / SR
    throat = 1 + 0.16 * np.sin(TAU * round(9 * long / 2) / long * 2 * t)
    x = band(noise(long), 260, 1100) * throat + 0.35 * band(noise(long), 1200, 2600)
    x += tone(long, 146, [(1, 0.55), (2, 0.4), (3, 0.16), (5, 0.06)], 0.3, 4)
    keep("vacuum", x, 0.030, 2900)
    turn = np.sin(TAU * round(2.6 * long / 2) / long * 2 * t)                        # it goes round and round
    x = band(noise(long), 170, 700) * (1 + 0.45 * turn) + 0.55 * band(noise(long), 700, 2000) * (1 - 0.45 * turn)
    x += tone(long, 98, [(1, 0.7), (2, 0.5), (3, 0.25), (4, 0.12)], 0.5, 2.5)
    x += tone(long, 294, [(1, 0.16), (1.5, 0.12)], 0.8, 5)
    keep("cyclone", x, 0.032, 2600)
    x = grains(long, 260, 240, 900, 0.010, circle=True) + 0.6 * band(noise(long), 250, 900) * (1 + 0.6 * np.sin(TAU * 11.25 * t))
    keep("gobble", x, 0.030, 1900)               # moss rattling up the pipe
    for n in range(4):                           # and down: thup
        long2 = 0.13
        t2 = np.arange(int(long2 * SR)) / SR
        x = np.sin(TAU * np.cumsum(150 + 40 * n + 1900 * t2) / SR) * np.exp(-t2 * 30) * np.clip(t2 * 300, 0, 1)
        x += 0.25 * band(noise(long2), 300, 1200) * np.exp(-t2 * 45)
        keep("gulp%d" % n, x, 0.030, 1800)


def water():
    long = 2.4
    t = np.arange(int(long * SR)) / SR
    pump = 1 + 0.10 * np.sin(TAU * 25 * t)
    x = band(noise(long), 900, 4200) * pump + 0.45 * band(noise(long), 220, 700) + tone(long, 75, [(1, 0.30), (2, 0.24), (3, 0.1)])
    keep("sprayer", x, 0.030, 4600)              # a tight, hard jet
    x = band(noise(long), 550, 3000) * (1 + 0.12 * np.sin(TAU * 12.5 * t)) + 0.7 * band(noise(long), 160, 560)
    x += tone(long, 392, [(1, 0.12), (1.5, 0.08)], 0.6, 5)
    keep("sprayer2", x, 0.031, 3600)             # a broad curtain of it
    x = band(noise(long), 600, 2800) * 0.8 + 0.5 * band(noise(long), 160, 560)
    bells = np.zeros(len(t))
    for n in range(26):                          # starlight in the water
        hz = 784 * 2 ** (rng.choice([0, 2, 4, 7, 9, 12]) / 12)
        k = int(rng.random() * len(t)); s = t[:int(0.55 * SR)]
        bells[(k + np.arange(len(s))) % len(t)] += np.sin(TAU * hz * s) * np.exp(-s * 8) * np.clip(s * 250, 0, 1) * rng.uniform(0.4, 1)
    keep("star_sprayer", x + 1.1 * bells, 0.031, 3600)
    x = band(noise(long), 350, 1900) * (1 + 0.35 * band(noise(long), 6, 30)) + 0.7 * grains(long, 900, 500, 2300, 0.003, circle=True)
    keep("splash", x, 0.030, 3200)               # where it meets the stone
    m = int(0.26 * SR); s = np.arange(m) / SR
    keep("burst", band(noise(0.26), 500, 3400) * np.exp(-s * 13) * np.clip(s * 160, 0, 1) + 0.8 * np.sin(TAU * (130 - 160 * s) * s) * np.exp(-s * 22), 0.036, 4000)


def staffs():
    def glide(m, a, b, bend=1.0):
        return TAU * np.cumsum(a + (b - a) * np.linspace(0, 1, m) ** bend) / SR

    def sweep(long, path, wide):                 # wind: a band of noise whose pitch moves
        m = int(long * SR); out = np.zeros(m); size = 1024; win = np.hanning(size)
        for k in range(0, m - size, size // 4):
            hz = path((k + size / 2) / m)
            out[k:k + size] += band(rng.standard_normal(size), hz / wide, hz * wide, 3) * win * 0.5
        return out
    # the wind staff: air drawn in, then a gust that goes by
    m = int(0.42 * SR); keep("wind_call", sweep(0.42, lambda f: 380 + 700 * f, 1.5) * np.linspace(0, 1, m) ** 1.6 * swell(m, 0.05, 0.08), 0.030, 3000)
    long = 1.15; m = int(long * SR); f = np.linspace(0, 1, m)
    x = sweep(long, lambda q: 300 + 1300 * np.exp(-((q - 0.22) / 0.2) ** 2), 1.9) * swell(m, 0.12, 0.85, 1.5)
    x += 0.35 * sweep(long, lambda q: 900 + 500 * np.sin(q * 7), 1.12) * swell(m, 0.25, 0.7, 2)      # it whistles a little
    x += 0.8 * np.sin(glide(m, 110, 42)) * np.exp(-f * 9)
    keep("wind_cast", x, 0.048, 3000)

    def voices(long, notes, rise, fall, shimmer):
        m = int(long * SR); t = np.arange(m) / SR; out = np.zeros(m)
        for k, hz in enumerate(notes):
            for det in (-0.004, 0.0, 0.005):
                out += np.sin(TAU * hz * (1 + det) * t + 0.35 * np.sin(TAU * 5.2 * t + k)) + 0.35 * np.sin(TAU * hz * 2 * (1 + det) * t) + 0.12 * np.sin(TAU * hz * 3 * t)
        out = out / np.sqrt(np.mean(out ** 2)) * swell(m, rise, fall, 1.3)
        for _ in range(shimmer):
            hz = rng.choice(notes) * rng.choice([2, 4]); k = int(rng.uniform(0.05, 0.6) * m); s = t[:m - k]
            out[k:] += 0.35 * np.sin(TAU * hz * s) * np.exp(-s * 9) * np.clip(s * 200, 0, 1)
        return out
    # the ancient staff: low voices, and the ground under them
    m = int(0.42 * SR); keep("ancient_call", voices(0.42, [146.8, 220.0], 0.9, 0.1, 0), 0.026, 2000)
    long = 1.5; m = int(long * SR); f = np.linspace(0, 1, m)
    x = voices(long, [146.8, 220.0, 293.7, 349.2], 0.07, 0.9, 7) + 1.3 * np.sin(glide(m, 95, 36)) * np.exp(-f * 7) + 0.45 * sweep(long, lambda q: 320 + 500 * (1 - q), 1.8) * swell(m, 0.1, 0.8, 2)
    keep("ancient_cast", x, 0.036, 2600)
    # the sun staff: a warm major chord that opens like a door
    keep("sun_call", voices(0.42, [220.0, 329.6], 0.9, 0.1, 2), 0.026, 2600)
    long = 1.4; m = int(long * SR); f = np.linspace(0, 1, m)
    x = voices(long, [220.0, 277.2, 329.6, 440.0], 0.10, 0.88, 14) + 0.55 * sweep(long, lambda q: 500 + 1300 * q, 1.7) * swell(m, 0.15, 0.8, 1.6) + 0.9 * np.sin(glide(m, 120, 55)) * np.exp(-f * 9)
    keep("sun_cast", x, 0.038, 3400)


def sponge():
    """Wet: a squelch, and now and then a squeak."""
    for n in range(4):
        long = 0.22; m = int(long * SR); t = np.arange(m) / SR
        x = band(noise(long), 320, 1700) * swell(m, 0.3, 0.6, 1.2) * (1 + 0.5 * np.sin(TAU * (28 + 5 * n) * t))
        bub = lambda: np.clip(rng.normal(0.5, 0.2), 0, 0.9)
        x += 0.5 * grains(long, 14, 500, 1500, 0.005, bub)
        if n % 2:
            x += 0.28 * np.sin(TAU * np.cumsum(620 + 130 * n * t / long) / SR) * swell(m, 0.5, 0.4, 2.5)
        keep("sponge%d" % n, x, 0.036, 2600)


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    import sys                                  # python3 make_voices.py scrapers: only those
    for make in [one for one in (brushes, rotary, scrapers, hands, suction, water, staffs, sponge) if len(sys.argv) < 2 or one.__name__ in sys.argv]:
        make()
