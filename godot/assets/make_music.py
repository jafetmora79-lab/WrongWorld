"""The game's music, written here note by note and played by sampled instruments.

    apt-get install fluidsynth fluid-soundfont-gm      (FluidR3 GM, MIT licence, by Frank Wen)
    python3 assets/make_music.py [name ...]            -> assets/music/*.ogg

One tune runs through it all: a lullaby, because he is asleep. Every piece loops:
it is played twice over and the second time is kept, so the last notes of the end
ring on under the beginning.
"""
import pathlib, random, struct, subprocess, sys, tempfile

HERE = pathlib.Path(__file__).parent / "music"
FONT = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
TICKS = 480
NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
GUITAR, HARP, BASS, STRINGS, SLOW, CHOIR, HORN, OBOE, CLARINET, FLUTE, WHISTLE, CELESTA, BOX, GLOCK, PAD, CELLO, TREMOLO, PIZZ, TIMPANI = \
    24, 46, 32, 48, 49, 52, 60, 68, 71, 73, 74, 8, 10, 9, 89, 42, 44, 45, 47


def pitch(name):
    n = NAMES[name[0]]
    for c in name[1:]:
        n += {"#": 1, "b": -1}.get(c, 0)
    return n + 12 * (int(name[-1]) + 1)


class Piece:
    def __init__(self, beat, bars, per_bar, seed=1):
        self.bpm, self.bars, self.per = beat, bars, per_bar
        self.notes = []          # beat, length, pitch, loudness, channel
        self.parts = []          # programme, loudness, place left to right, echo
        self.rng = random.Random(seed)

    def part(self, programme, loud=90, place=64, echo=60):
        self.parts.append((programme, loud, place, echo))
        n = len(self.parts) - 1
        return n + (n >= 9)      # channel 10 is drums

    def play(self, who, at, length, note, loud=70, loose=0.012):
        p = pitch(note) if isinstance(note, str) else note
        at += self.rng.gauss(0, loose)
        self.notes.append((max(at, 0.0), length, p, int(max(8, min(120, loud + self.rng.gauss(0, 3)))), who))

    def tune(self, who, bar, text, loud=74, shift=0, hold=0.97):
        """'A4:1 D5:1.5 -:0.5' from the start of a bar."""
        at = bar * self.per
        for word in text.split():
            note, length = word.split(":")
            length = float(length)
            if note != "-":
                lift = 5 if at % self.per == 0 else 0
                self.play(who, at, length * hold, pitch(note) + shift, loud + lift)
            at += length

    def file(self, path):
        whole = self.bars * self.per
        tracks = [struct.pack(">BBB", 0, 0xFF, 0x51) + b"\x03" + int(60e6 / self.bpm).to_bytes(3, "big") + b"\x00\xff\x2f\x00"]
        for n, (programme, loud, place, echo) in enumerate(self.parts):
            c = n + (n >= 9)
            events = [(0, 0, bytes([0xC0 | c, programme]))]
            for number, value in ((7, loud), (10, place), (91, echo), (93, 12)):
                events.append((0, 0, bytes([0xB0 | c, number, value])))
            for again in range(2):
                for at, length, p, v, who in self.notes:
                    if who == c:
                        a = int((at + again * whole) * TICKS)
                        events.append((a, 2, bytes([0x90 | c, p, v])))
                        events.append((a + max(int(length * TICKS), 30), 1, bytes([0x80 | c, p, 0])))
            events.sort(key=lambda e: (e[0], e[1]))
            out, now = b"", 0
            for at, _, data in events:
                gap, code = at - now, b""
                code = bytes([gap & 127])
                gap >>= 7
                while gap:
                    code = bytes([gap & 127 | 128]) + code
                    gap >>= 7
                out += code + data
                now = at
            tracks.append(out + b"\x00\xff\x2f\x00")
        data = b"MThd" + struct.pack(">IHHH", 6, 1, len(tracks), TICKS)
        for t in tracks:
            data += b"MTrk" + struct.pack(">I", len(t)) + t
        path.write_bytes(data)
        return whole * 60.0 / self.bpm


# ---------- the lullaby ----------

TUNE_A = "A4:1 D5:1 E5:1  F#5:2 E5:1  D5:1 B4:1 D5:1  A4:3  B4:1 D5:1 E5:1  F#5:1.5 G5:0.5 F#5:1  E5:2 D5:1  E5:3"
TUNE_B = "A4:1 D5:1 E5:1  F#5:2 A5:1  B5:1.5 A5:0.5 F#5:1  E5:2 D5:1  B4:1 D5:1 F#5:1  E5:1.5 D5:0.5 C#5:1  D5:3  D5:2 -:1"
BRIDGE = "F#5:2 B5:1  A5:2 F#5:1  G5:1 F#5:1 D5:1  F#5:3  E5:1 G5:1 B5:1  A5:1.5 G5:0.5 F#5:1  G5:1 E5:1 D5:1  E5:3"
CHORDS_A = ["D", "Bm", "G", "D", "G", "D/F#", "Em", "A"]
CHORDS_B = ["D", "Bm", "G", "A", "G", "A", "D", "D"]
CHORDS_BRIDGE = ["Bm", "F#m", "G", "D", "Em", "D/F#", "G", "A"]
SHAPES = {"D": ["D3", "A3", "D4", "F#4"], "Bm": ["B2", "F#3", "B3", "D4"], "G": ["G2", "D3", "B3", "D4"], "D/F#": ["F#2", "A3", "D4", "F#4"],
          "Em": ["E3", "B3", "E4", "G4"], "A": ["A2", "E3", "A3", "C#4"], "F#m": ["F#2", "C#3", "A3", "C#4"], "Asus": ["A2", "E3", "A3", "D4"],
          "Bm7": ["B2", "F#3", "A3", "D4"], "Gmaj": ["G2", "D3", "F#3", "B3"], "Dadd": ["D3", "A3", "E4", "F#4"], "Em7": ["E3", "B3", "D4", "G4"], "F#m7": ["F#2", "C#3", "E3", "A3"]}


def rocking(p, who, bar, chords, loud, up=0):
    """Six gentle notes to the bar, like a cradle."""
    for n, c in enumerate(chords):
        s = [pitch(x) + up for x in SHAPES[c]]
        for k, i in enumerate([0, 2, 3, 1, 3, 2]):
            p.play(who, (bar + n) * p.per + k * 0.5, 1.4, s[i], loud + (7 if k == 0 else 0))


def held(p, who, bar, chords, loud, up=0, pick=(1, 2, 3)):
    for n, c in enumerate(chords):
        for i in pick:
            p.play(who, (bar + n) * p.per, p.per * 1.02, pitch(SHAPES[c][i]) + up, loud, 0.03)


def roots(p, who, bar, chords, loud, beats=(0,), up=0):
    for n, c in enumerate(chords):
        for b in beats:
            p.play(who, (bar + n) * p.per + b, p.per / len(beats) * 0.9, pitch(SHAPES[c][0]) + up, loud)


def day():
    p = Piece(96, 64, 3, 3)
    guitar = p.part(GUITAR, 92, 48, 50)
    harp = p.part(HARP, 74, 84, 70)
    bass = p.part(BASS, 66, 64, 30)
    flute = p.part(FLUTE, 80, 70, 80)
    oboe = p.part(OBOE, 62, 50, 80)
    strings = p.part(SLOW, 58, 64, 80)
    glock = p.part(GLOCK, 40, 92, 90)
    cello = p.part(CELLO, 58, 40, 80)
    rocking(p, guitar, 0, ["D", "Gmaj", "D", "Asus"], 58)
    for start, a in ((4, 0), (36, 1)):
        rocking(p, guitar, start, CHORDS_A + CHORDS_B, 60)
        roots(p, bass, start, CHORDS_A + CHORDS_B, 62)
        p.tune(oboe if a else flute, start, TUNE_A, 66)
        p.tune(flute, start + 8, TUNE_B, 70)
        held(p, strings, start + 8, CHORDS_B, 44)
        if a:
            p.tune(cello, start + 8, "F#3:3 D3:3 B2:3 C#3:2 E3:1 D3:3 C#3:2 E3:1 F#3:3 D3:3", 58)
            held(p, strings, start, CHORDS_A, 40)
            for bar, note in ((1, "F#6"), (3, "D6"), (5, "A6"), (7, "E6"), (9, "F#6"), (11, "E6"), (14, "A6")):
                p.play(glock, (start + bar) * 3 + 1, 1, note, 48)
    # the bridge: harp takes over the rocking
    rocking(p, harp, 20, CHORDS_BRIDGE, 60)
    roots(p, bass, 20, CHORDS_BRIDGE, 56)
    p.tune(oboe, 20, BRIDGE, 62)
    held(p, strings, 20, CHORDS_BRIDGE, 46)
    # nothing but the valley for a while
    quiet = ["D", "Gmaj", "Bm7", "Asus", "Dadd", "Gmaj", "Em7", "A"]
    rocking(p, guitar, 28, quiet, 52)
    p.tune(harp, 28, "-:1 A5:1 F#5:1 D5:3 -:1 F#5:1 D5:1 E5:3 -:1 A5:1 F#5:1 B5:3 -:1 G5:1 E5:1 C#5:3", 54)
    # and out, the way it came in
    for bar, up in ((52, 0), (60, 0)):
        rocking(p, guitar, bar, quiet[:4], 50)
        roots(p, bass, bar, quiet[:4], 48)
    rocking(p, harp, 56, quiet[4:], 50)
    held(p, strings, 52, quiet, 40)
    p.tune(cello, 52, "D3:3 B2:3 D3:2 F#3:1 E3:3 F#3:3 D3:3 E3:2 D3:1 C#3:3", 52)
    p.tune(flute, 56, "A5:2 F#5:1 D5:3 E5:1.5 F#5:0.5 G5:1 E5:3", 56)
    return p


def night():
    p = Piece(66, 28, 4, 5)
    box = p.part(CELESTA, 84, 76, 100)
    harp = p.part(HARP, 78, 44, 90)
    pad = p.part(PAD, 56, 64, 100)
    strings = p.part(SLOW, 46, 64, 100)
    cello = p.part(CELLO, 62, 52, 90)
    flute = p.part(WHISTLE, 44, 84, 110)
    turn = ["Bm7", "Gmaj", "Dadd", "Asus", "Em7", "Gmaj", "F#m7", "Asus"]
    chords = turn + ["Gmaj", "Dadd", "Em7", "Bm7", "Gmaj", "F#m7", "Em7", "Asus"] + turn + ["Gmaj", "Asus", "Dadd", "Dadd"]
    for n, c in enumerate(chords):
        s = [pitch(x) for x in SHAPES[c]]
        for i in (1, 2, 3):
            p.play(pad, n * 4, 4.1, s[i], 50, 0.03)
        if 8 <= n < 24:
            for i in (0, 2):
                p.play(strings, n * 4, 4.05, s[i], 44, 0.03)
        for k, i in enumerate([0, 1, 2, 3, 2, 1] if n % 2 == 0 else [0, 2, 3, 2]):
            p.play(harp, n * 4 + k * (0.5 if n % 2 == 0 else 1.0), 2.2, s[i], 50 - k * 2)
    # the lullaby, half remembered
    p.tune(box, 2, "A5:1.5 D6:0.5 E6:2 F#6:3 E6:1", 56, 0, 1.4)
    p.tune(box, 5, "D6:1 B5:1 D6:2 A5:4", 54, 0, 1.4)
    p.tune(cello, 8, "D3:4 F#3:3 E3:1 G3:4 F#3:4 D3:3 B2:1 C#3:2 E3:2 B2:4 A2:4", 58)
    p.tune(box, 9, "-:2 A5:1 F#5:1 -:4 -:2 D6:1 B5:1 -:4 -:2 E6:1 C#6:1 -:4", 48, 0, 1.4)
    p.tune(box, 16, "B5:1.5 D6:0.5 F#6:2 E6:3 D6:1 A5:1.5 D6:0.5 E6:2 D6:4", 56, 0, 1.4)
    p.tune(flute, 20, "B5:3 A5:1 F#5:4 E5:2 F#5:1 A5:1 E5:4", 46)
    p.tune(box, 24, "B5:1 D6:1 F#6:2 E6:2 C#6:2 D6:4 -:4", 52, 0, 1.4)
    return p


def title():
    p = Piece(76, 36, 3, 7)
    harp = p.part(HARP, 88, 48, 90)
    horn = p.part(HORN, 66, 72, 90)
    flute = p.part(FLUTE, 60, 84, 100)
    choir = p.part(CHOIR, 56, 64, 110)
    strings = p.part(SLOW, 72, 64, 90)
    low = p.part(CELLO, 62, 44, 80)
    glock = p.part(GLOCK, 38, 96, 100)
    rocking(p, harp, 0, ["D", "Gmaj", "D", "Asus"], 58)
    held(p, choir, 0, ["D", "Gmaj", "D", "Asus"], 40, 12)
    rocking(p, harp, 4, CHORDS_A + CHORDS_B, 60)
    held(p, strings, 4, CHORDS_A + CHORDS_B, 48)
    p.tune(horn, 4, TUNE_A, 62, -12)
    p.tune(flute, 12, TUNE_B, 66)
    held(p, choir, 12, CHORDS_B, 44, 12)
    rocking(p, harp, 20, CHORDS_BRIDGE + CHORDS_B, 64)
    held(p, strings, 20, CHORDS_BRIDGE + CHORDS_B, 58)
    held(p, choir, 20, CHORDS_BRIDGE + CHORDS_B, 52, 12)
    roots(p, low, 20, CHORDS_BRIDGE + CHORDS_B, 62)
    p.tune(horn, 20, BRIDGE, 68, -12)
    p.tune(flute, 20, BRIDGE, 60)
    p.tune(flute, 28, TUNE_B, 66)
    p.tune(horn, 28, TUNE_B, 62, -12)
    for bar, note in ((6, "D6"), (10, "B5"), (19, "A6"), (23, "F#6"), (27, "E6"), (30, "F#6"), (35, "D6")):
        p.play(glock, bar * 3 + 1, 2, note, 48)
    return p


def raid():
    p = Piece(112, 32, 4, 9)
    low = p.part(CELLO, 88, 50, 50)
    pizz = p.part(PIZZ, 78, 80, 50)
    shiver = p.part(TREMOLO, 58, 64, 70)
    horn = p.part(HORN, 72, 74, 80)
    drum = p.part(TIMPANI, 74, 60, 60)
    choir = p.part(CHOIR, 52, 64, 100)
    ground = ["D", "D", "Bb", "A", "D", "F", "Gm", "A"]
    tones = {"D": ("D2", "F4", "A4"), "Bb": ("Bb1", "F4", "Bb4"), "A": ("A1", "E4", "C#5"), "F": ("F2", "F4", "C5"), "Gm": ("G2", "G4", "Bb4")}
    for n in range(32):
        root, a, b = tones[ground[n % 8]]
        r = pitch(root) + 12
        for k, step in enumerate([0, 0, 7, 0, 12, 0, 7, 0]):
            p.play(low, n * 4 + k * 0.5, 0.36, r + step, 66 + (12 if k in (0, 4) else 0))
        if n >= 8:
            for k in (1, 3):
                p.play(pizz, n * 4 + k, 0.5, pitch(a) + (0 if k == 1 else 0), 60)
                p.play(pizz, n * 4 + k + 0.5, 0.5, pitch(b), 54)
        for note in (a, b):
            p.play(shiver, n * 4, 4.05, note, 42 + (n % 8) * 2, 0.02)
        p.play(drum, n * 4, 1, "D2" if ground[n % 8] != "A" else "A2", 60)
        if n % 4 == 3:
            for k in range(4):
                p.play(drum, n * 4 + 2 + k * 0.5, 0.5, "A2", 44 + k * 7)
    # the lullaby turned dark
    p.tune(horn, 8, "A3:1 D4:1 E4:2 F4:3 E4:1 D4:2 Bb3:2 A3:4 Bb3:1 D4:1 E4:2 F4:2 G4:1 F4:1 G4:2 D4:2 C#4:4", 70)
    p.tune(choir, 16, "D5:4 F5:4 F5:4 E5:4 D5:4 F5:4 G5:4 E5:4", 52)
    p.tune(horn, 24, "A3:1 D4:1 E4:2 F4:3 A4:1 Bb4:2 F4:2 E4:4 F4:2 D4:2 C4:2 F4:2 G4:2 Bb3:2 C#4:4", 70)
    return p


def spell():
    """Bodkin's great moment, 32 seconds: hushed, winding up, and at 18 seconds the sun comes out."""
    p = Piece(90, 16, 3, 11)
    box = p.part(CELESTA, 84, 78, 100)
    pizz = p.part(PIZZ, 72, 50, 60)
    shiver = p.part(TREMOLO, 60, 64, 90)
    choir = p.part(CHOIR, 72, 64, 110)
    horn = p.part(HORN, 78, 74, 90)
    strings = p.part(SLOW, 82, 64, 90)
    harp = p.part(HARP, 92, 48, 90)
    flute = p.part(FLUTE, 72, 82, 100)
    glock = p.part(GLOCK, 48, 96, 100)
    low = p.part(CELLO, 74, 44, 80)
    # he tiptoes out with the jar
    for bar, (a, b, c) in enumerate([("B2", "D4", "F#4"), ("G2", "D4", "B3"), ("E3", "G3", "B3"), ("F#2", "C#4", "A#3")]):
        p.play(pizz, bar * 3, 0.5, a, 62)
        p.play(pizz, bar * 3 + 1, 0.5, b, 50)
        p.play(pizz, bar * 3 + 2, 0.5, c, 50)
    p.tune(box, 0, "F#5:1 B5:1 C#6:1  D6:2 B5:1  G5:1 B5:1 E6:1  C#6:3", 60, 0, 1.3)
    # round and round, a little higher every time
    rise = [("B2", "F#4", "B4", "D5"), ("C#3", "G4", "B4", "E5"), ("D3", "A4", "D5", "F#5"), ("E3", "B4", "E5", "G5"), ("A2", "C#5", "E5", "A5")]
    for n, (a, b, c, d) in enumerate(rise):
        bar = 4 + n
        p.play(low, bar * 3, 3, a, 54 + n * 5)
        for x in (b, c, d):
            p.play(shiver, bar * 3, 3.05, x, 34 + n * 9, 0.02)
        if n > 1:
            p.play(choir, bar * 3, 3.05, d, 40 + n * 7, 0.02)
            p.play(choir, bar * 3, 3.05, b, 38 + n * 7, 0.02)
        for k in range(6):
            p.play(harp, bar * 3 + k * 0.5, 1.2, pitch((b, c, d)[k % 3]) + 12 * (k // 3), 46 + n * 6 + k)
    for k in range(9):                                 # up the harp, into the light
        p.play(harp, 26 + k / 9, 1.5, ["A3", "C#4", "E4", "G4", "A4", "C#5", "E5", "G5", "A5"][k], 62 + k * 2)
    # and there he is
    chords = ["D", "G", "D/F#", "A", "G", "A", "D"]
    rocking(p, harp, 9, chords, 66)
    held(p, strings, 9, chords, 66)
    held(p, choir, 9, chords[:4], 56, 12)
    roots(p, low, 9, chords, 66)
    p.tune(horn, 9, "A3:1 D4:1 E4:1  F#4:2 A4:1  B4:1.5 A4:0.5 F#4:1  E4:3", 76)
    p.tune(flute, 9, "A5:1 D6:1 E6:1  F#6:2 E6:1  D6:1.5 A5:0.5 B5:1  C#6:3  B5:1 D6:1 F#6:1  E6:1.5 D6:0.5 C#6:1  D6:3", 66)
    for at, note in ((27, "D6"), (27.5, "F#6"), (28, "A6"), (33.4, "A6"), (45, "D6")):
        p.play(glock, at, 2, note, 60)
    return p


def dragon():
    """The dragon and the waking, 50 seconds. Shadow; fire at 8; his eyes at 17.6; the hand
    at 21.4; the blow at 32; and from 37 the lullaby, wide awake at last."""
    p = Piece(120, 25, 4, 21)
    low = p.part(CELLO, 92, 50, 60)
    shiver = p.part(TREMOLO, 70, 64, 80)
    brass = p.part(HORN, 92, 74, 80)
    drum = p.part(TIMPANI, 84, 60, 70)
    choir = p.part(CHOIR, 82, 64, 110)
    pizz = p.part(PIZZ, 74, 84, 50)
    strings = p.part(SLOW, 90, 64, 90)
    harp = p.part(HARP, 88, 46, 90)
    flute = p.part(FLUTE, 74, 84, 100)
    p.part(PAD, 1, 64, 0)                               # (keeps the bells off the drum channel)
    glock = p.part(GLOCK, 52, 96, 100)
    # the words; hushed
    p.tune(harp, 0, "A4:1 D5:1 E5:1 F#5:1  E5:2 -:2", 58)
    held(p, strings, 0, ["Asus"], 46)
    # a shadow on the mountains
    for n in range(2):
        p.play(low, 8 + n * 4, 4, "D2", 60 + n * 10)
        for x in ("D4", "F4", "G#4"):
            p.play(shiver, 8 + n * 4, 4.05, x, 44 + n * 16, 0.02)
        for k in range(4):
            p.play(drum, 8 + n * 4 + k, 0.6, "D2", 40 + n * 14 + k * 3)
    # fire
    bass = ["D", "Bb", "Gm", "A", "D", "Bb"]
    tones = {"D": ("D3", "F4", "A4", "D5"), "Bb": ("Bb2", "F4", "Bb4", "D5"), "Gm": ("G2", "G4", "Bb4", "D5"), "A": ("A2", "E4", "G4", "C#5")}
    for n in range(4):
        root, a, b, c = tones[bass[n]]
        r, at = pitch(root), 16 + n * 4
        for k, step in enumerate([0, 0, 12, 0, 7, 0, 12, 7]):
            p.play(low, at + k * 0.5, 0.36, r + step, 80 + (12 if k % 4 == 0 else 0))
            p.play(pizz, at + k * 0.5, 0.3, pitch([a, b, c][k % 3]), 64)
        for x in (a, b, c):
            p.play(shiver, at, 4.05, x, 66, 0.02)
        for k in (0, 1.5, 2, 3, 3.5):
            p.play(drum, at + k, 0.5, "D2" if bass[n] != "A" else "A2", 70)
    p.tune(brass, 4, "D4:1.5 A3:0.5 D4:1 F4:1  E4:1.5 D4:0.5 Bb3:2  D4:1.5 G4:0.5 F4:1 D4:1  C#4:4", 84)
    p.tune(choir, 4, "D5:4 D5:4 D5:4 C#5:4", 66)
    # everything stops: his face. One low note, and his eyes
    p.play(low, 32, 8, "D2", 62)
    p.play(shiver, 33, 2.4, "A4", 34, 0.02)
    for x in ("D3", "A3", "D4", "F#4"):
        p.play(choir, 35.2, 5, x, 74, 0.02)
        p.play(brass, 35.2, 4.6, x, 56, 0.02)
    p.play(glock, 35.2, 2, "D6", 58)
    for k in range(8):
        p.play(drum, 38 + k * 0.25, 0.3, "A2", 44 + k * 5)
    # the hand, and the flames break on it
    for n, (r, chord) in enumerate([("D2", ("D4", "A4", "D5")), ("Bb1", ("F4", "Bb4", "D5"))]):
        at = 40 + n * 4 + (2.8 if n == 0 else 0)
        p.play(low, at, 4, r, 92)
        for x in chord:
            p.play(brass, at, 3.6 if n else 1.2, x, 82, 0.02)
            p.play(choir, at, 3.8 if n else 1.2, x, 78, 0.02)
        p.play(drum, at, 1.5, "D2", 104)
    for x in ("E4", "G4", "Bb4", "C#5"):
        p.play(shiver, 40, 2.8, x, 72, 0.02)
        p.play(shiver, 48, 2, x, 46, 0.02)
    # "No."
    for x in ("D2", "D3"):
        p.play(low, 52.6, 5, x, 96)
        p.play(brass, 52.6, 4, pitch(x) + 12, 74)
    p.play(drum, 52.6, 2, "D2", 96)
    # it comes for him: his own tune underneath, climbing
    for n in range(12):
        p.play(low, 58 + n * 0.5, 0.36, pitch("D3") + [0, 0, 2, 2, 4, 4, 5, 5, 7, 7, 9, 11][n], 78 + n * 2)
        p.play(drum, 58 + n * 0.5, 0.4, "D2" if n % 2 == 0 else "A2", 58 + n * 4)
    p.tune(brass, 14.5, "A3:1 D4:1 E4:1 F#4:1 G4:1 A4:1", 88)
    for x in ("A4", "D5", "F#5"):
        p.play(shiver, 58, 6, x, 64, 0.02)
    # the blow
    for x in ("D3", "A3", "D4", "F#4", "A4"):
        p.play(brass, 64, 4, x, 92, 0.01)
        p.play(choir, 64, 5, pitch(x) + 12, 84, 0.02)
    p.play(low, 64, 4, "D2", 104)
    p.play(drum, 64, 2, "D2", 112)
    for k in range(10):                                # away it goes, higher and smaller
        p.play(harp, 67 + k * 0.4, 1, pitch("D5") + [0, 2, 4, 7, 9, 12, 14, 16, 19, 21][k], 66 - k * 3)
    p.play(glock, 71.8, 2, "D7", 60)
    # he breathes out, the sun comes up, and the lullaby is no lullaby any more
    chords = ["D", "Bm", "G", "A", "D", "G", "D"]
    for n, chord in enumerate(chords):
        at = 74 + n * 3.6
        notes = [pitch(x) for x in SHAPES[chord]]
        for x in notes[1:]:
            p.play(strings, at, 3.65, x, 66 + min(n, 3) * 3, 0.02)
            if n >= 2:
                p.play(choir, at, 3.65, x + 12, 50, 0.02)
        p.play(low, at, 3.6, notes[0], 74)
        for k in range(6):
            p.play(harp, at + k * 0.6, 1.5, notes[1 + k % 3] + 12 * (k // 3), 54)
    at = 74
    for word in "A3:1.2 D4:1.2 E4:1.2 F#4:2.4 E4:1.2 D4:1.2 B3:1.2 D4:1.2 E4:3.6 A3:1.2 D4:1.2 F#4:1.2 G4:1.8 F#4:0.6 E4:1.2 D4:3.4".split():
        note, long = word.split(":")
        p.play(brass, at, float(long) * 0.97, note, 82)
        if at >= 81:
            p.play(flute, at, float(long) * 0.97, pitch(note) + 24, 62)
        at += float(long)
    return p


def reveal():
    """The name of the game: the lullaby's last line, broad, and home. Played once (slice/intro.gd)."""
    p = Piece(84, 4, 4, 9)
    horn = p.part(HORN, 88, 60, 80)
    strings = p.part(STRINGS, 74, 64, 80)
    choir = p.part(CHOIR, 56, 64, 90)
    harp = p.part(HARP, 80, 84, 80)
    glock = p.part(GLOCK, 56, 92, 90)
    low = p.part(CELLO, 80, 44, 70)
    drum = p.part(TIMPANI, 70, 64, 80)
    p.tune(horn, 0, "B4:1 D5:1 F#5:1 E5:1  D5:4", 84, -12)
    p.tune(glock, 0, "B5:1 D6:1 F#6:1 E6:1  D6:4", 62)
    for bar, chord in enumerate(["G", "D"]):
        beats = 2 if bar == 0 else 5
        for x in SHAPES[chord][1:]:
            p.play(strings, bar * 4, beats, x, 70)
            p.play(choir, bar * 4, beats, pitch(x) + 12, 50)
        p.play(low, bar * 4, beats, SHAPES[chord][0], 76)
    for x in SHAPES["A"][1:]:
        p.play(strings, 2, 2, x, 72)
        p.play(choir, 2, 2, pitch(x) + 12, 52)
    p.play(low, 2, 2, "A2", 76)
    for k in range(4):
        p.play(drum, 3 + k * 0.25, 0.3, "A2", 40 + k * 9)
    p.play(drum, 4, 2, "D3", 80)
    for k, x in enumerate(["D3", "A3", "D4", "F#4", "A4", "D5", "F#5", "A5", "D6"]):
        p.play(harp, 4 + k * 0.14, 3, x, 66)
    return p


# The opening film's own: one beat is one second, so a time here is a time in the scene
# (slice/tale.gd). Played once each, and silent at the end.
BASSOON, TROMBONE = 70, 57


def scheme():
    """The man with the map: on tiptoe, very pleased with himself. At 9 he sees the giant."""
    p = Piece(60, 17, 1, 31)
    pizz = p.part(PIZZ, 92, 50, 50)
    bassoon = p.part(BASSOON, 88, 74, 60)
    clarinet = p.part(CLARINET, 62, 40, 70)
    shiver = p.part(TREMOLO, 60, 64, 80)
    strings = p.part(SLOW, 92, 64, 90)
    horn = p.part(HORN, 84, 72, 90)
    low = p.part(CELLO, 84, 46, 70)
    drum = p.part(TIMPANI, 72, 60, 80)
    steps = [("D3", "F4", "A3"), ("C#3", "E4", "A3"), ("D3", "F4", "A3"), ("G2", "D4", "Bb3"), ("Bb2", "F4", "D4"), ("A2", "E4", "C#4")]
    for n, (a, b, c) in enumerate(steps):                # creeping, a step and a half to the second
        at = n * 1.4
        p.play(pizz, at, 0.4, a, 74, 0.005)
        p.play(pizz, at + 0.35, 0.3, b, 48, 0.005)
        p.play(pizz, at + 0.70, 0.4, pitch(a) + (7 if n % 2 else 12), 60, 0.005)
        p.play(pizz, at + 1.05, 0.3, c, 48, 0.005)
    # the lullaby, with a sneer
    for at, long, note, loud in ((1.4, 0.32, "A2", 66), (1.75, 0.32, "D3", 70), (2.1, 0.32, "E3", 70), (2.45, 0.62, "F3", 78), (3.15, 0.3, "E3", 68), (3.5, 0.3, "D3", 70),
                                 (4.2, 0.32, "Bb2", 68), (4.55, 0.32, "D3", 72), (4.9, 0.62, "G3", 80), (5.6, 0.32, "F3", 74), (5.95, 0.32, "E3", 70), (6.3, 0.62, "D3", 74), (7.0, 0.32, "C#3", 74), (7.35, 0.32, "E3", 78), (7.7, 0.32, "G3", 82), (8.05, 0.6, "Bb3", 88)):
        p.play(bassoon, at, long, note, loud, 0.005)
    for at in (3.85, 6.65):                              # a snigger
        for k, note in enumerate(("A4", "G#4", "A4", "F4")):
            p.play(clarinet, at + k * 0.11, 0.09, note, 62, 0.003)
    for note, loud in (("E4", 44), ("G4", 46), ("C#5", 48)):       # his tower goes up
        p.play(shiver, 7.0, 0.8, note, loud, 0.01)
        p.play(shiver, 7.8, 0.95, pitch(note) + 3, loud + 14, 0.01)
    # and there he sits, in the evening sun
    for note in ("D2", "A2", "D3", "F#3", "A3", "D4"):
        p.play(strings, 9.0, 2.5, note, 78, 0.02)
    p.play(low, 9.0, 2.5, "D2", 84)
    p.play(drum, 9.0, 1.5, "D2", 74, 0.004)
    p.play(horn, 9.15, 0.75, "A3", 76)
    p.play(horn, 9.9, 1.5, "D4", 82)
    # oh.
    p.play(bassoon, 12.0, 0.34, "Bb2", 74, 0.005)
    p.play(bassoon, 12.4, 0.34, "A2", 68, 0.005)
    p.play(bassoon, 12.8, 0.7, "D2", 72, 0.005)
    p.play(pizz, 12.8, 0.5, "D2", 74, 0.005)
    return p


def curse():
    """Hushed night; dark gathering from 2.6; it strikes at 5.4; then he fights sleep, and
    the lullaby goes slower and slower as he sinks: over at 12.6, down at 17.7."""
    p = Piece(60, 23, 1, 37)
    box = p.part(CELESTA, 78, 80, 110)
    strings = p.part(SLOW, 90, 64, 100)
    shiver = p.part(TREMOLO, 78, 64, 80)
    choir = p.part(CHOIR, 90, 64, 110)
    low = p.part(CELLO, 92, 50, 80)
    brass = p.part(TROMBONE, 74, 72, 90)
    drum = p.part(TIMPANI, 88, 60, 80)
    oboe = p.part(OBOE, 76, 76, 100)
    harp = p.part(HARP, 80, 40, 90)
    for note in ("D3", "A3"):
        p.play(strings, 0.0, 3.4, note, 50, 0.02)
    for at, note in ((0.3, "A5"), (0.8, "D6"), (1.3, "E6"), (1.8, "F6")):
        p.play(box, at, 1.6, note, 52)
    # something is gathering
    for n, (a, b, c) in enumerate((("D4", "F4", "G#4"), ("Eb4", "G4", "A4"), ("F4", "G#4", "B4"), ("F#4", "A4", "C5"))):
        for x in (a, b, c):
            p.play(shiver, 2.6 + n * 0.7, 0.75, x, 40 + n * 15, 0.01)
        p.play(low, 2.6 + n * 0.7, 0.72, ("D2", "D2", "C#2", "C2")[n], 56 + n * 12)
    for k in range(20):
        p.play(drum, 3.2 + k * 0.11, 0.2, "D2", 26 + k * 3, 0.004)
    # it strikes
    p.play(drum, 5.4, 2, "D2", 104, 0.003)
    for x in ("D2", "A2", "D3", "F3"):
        p.play(brass, 5.4, 1.9, x, 88, 0.008)
    for x in ("D4", "F4", "A4", "D5"):
        p.play(choir, 5.4, 2.3, x, 78, 0.01)
    for k in range(4):                                   # and creeps through him
        p.play(low, 5.4 + k * 0.55, 0.5, ("D2", "Eb2", "D2", "C#2")[k], 86 - k * 4)
        for j, x in enumerate(("D5", "C#5", "A4", "G#4")):
            p.play(harp, 5.65 + k * 0.55 + j * 0.13, 0.8, pitch(x) - k, 58 - k * 3)
    # he will not sleep. He will not
    for at, long, chord, loud in ((7.6, 1.6, ("G2", "D3", "Bb3", "D4"), 66), (9.2, 1.6, ("Bb2", "F3", "Bb3", "D4"), 60), (10.8, 1.7, ("A2", "E3", "A3", "C#4"), 52)):
        for x in chord:
            p.play(strings, at, long + 0.1, x, loud, 0.02)
        p.play(choir, at, long, pitch(chord[2]) + 12, loud - 14, 0.02)
    for at, long, note, loud in ((7.7, 0.5, "A4", 72), (8.2, 0.5, "D5", 76), (8.7, 0.6, "E5", 76), (9.3, 1.1, "F5", 80), (10.4, 0.6, "E5", 70), (11.0, 0.8, "D5", 62), (11.8, 1.0, "C#5", 52)):
        p.play(oboe, at, long, note, loud, 0.008)
    for at, loud in ((7.6, 66), (8.4, 60), (9.3, 56), (10.4, 50), (11.8, 44), (13.4, 38), (15.3, 32)):         # his heart, slower
        p.play(drum, at, 0.3, "D2", loud, 0.004)
        p.play(drum, at + 0.2, 0.3, "D2", loud - 14, 0.004)
    # and over he goes, a step lower with every bar, and is laid down like a child
    for at, long, chord, loud in ((12.5, 1.9, ("Bb2", "F3", "Bb3", "D4"), 56), (14.4, 1.8, ("G2", "D3", "G3", "Bb3"), 52), (16.2, 1.6, ("A2", "E3", "G3", "C#4"), 46), (17.7, 3.0, ("D2", "A2", "D3", "F3"), 44)):
        for x in chord:
            p.play(strings, at, long + 0.1, x, loud, 0.02)
        p.play(choir, at, long, pitch(chord[2]) + 12, loud - 12, 0.02)
    for at, long, note, loud in ((12.9, 0.7, "D5", 58), (13.7, 0.8, "C5", 54), (14.6, 0.8, "Bb4", 52), (15.5, 0.8, "A4", 48), (16.4, 1.2, "G4", 44), (17.8, 1.8, "F4", 40)):
        p.play(oboe, at, long, note, loud, 0.008)
    for at, note in ((14.0, "D6"), (15.1, "Bb5"), (16.3, "A5"), (18.0, "D5")):
        p.play(box, at, 1.8, note, 42)
    return p


def years():
    """A music box in an empty house, while the seasons go by; gargoyles at 7.4; at 9.8 our own
    wizard has an idea; at 15.6 we see how the last volunteer got on."""
    p = Piece(60, 24, 1, 41)
    box = p.part(BOX, 92, 72, 100)
    pad = p.part(PAD, 58, 64, 110)
    tick = p.part(PIZZ, 66, 40, 60)
    cello = p.part(CELLO, 78, 50, 90)
    shiver = p.part(TREMOLO, 72, 64, 80)
    brass = p.part(TROMBONE, 62, 74, 80)
    drum = p.part(TIMPANI, 74, 60, 70)
    clarinet = p.part(CLARINET, 78, 76, 80)
    harp = p.part(HARP, 78, 44, 90)
    for n, chord in enumerate((("B2", "F#3", "D4"), ("G2", "D3", "B3"), ("E3", "G3", "B3"), ("F#2", "C#3", "A3"))):
        for x in chord:
            p.play(pad, n * 1.85, 1.95, x, 54, 0.02)
        p.play(cello, n * 1.85, 1.8, pitch(chord[0]) + (12 if n != 2 else 0), 54)
    for k in range(15):                                  # the days
        p.play(tick, k * 0.4625 + 0.02, 0.2, "F#4" if k % 2 == 0 else "D4", 40, 0.004)
    for at, note in ((0.2, "F#5"), (0.66, "B5"), (1.12, "C#6"), (1.85, "D6"), (2.77, "C#6"), (3.24, "B5"), (3.7, "G5"), (4.16, "B5"), (4.62, "E5"), (5.55, "F#5"), (6.2, "A5"), (6.9, "C#5")):
        p.play(box, at, 1.4, note, 64, 0.008)
    # somebody else's valley now
    for x in ("D3", "F3", "G#3", "D4"):
        p.play(shiver, 7.4, 2.1, x, 62, 0.01)
    p.play(drum, 7.4, 1.2, "D2", 74, 0.004)
    p.play(drum, 8.5, 1.0, "D2", 60, 0.004)
    for at, long, note in ((7.5, 0.5, "D3"), (8.0, 0.45, "F3"), (8.45, 0.95, "E3")):
        p.play(brass, at, long, note, 70, 0.008)
    # hm
    for at, note in ((9.9, "D3"), (10.25, "A3"), (10.6, "D4"), (10.95, "F#4"), (11.3, "G3"), (11.6, "D4"), (11.9, "B4")):
        p.play(harp, at, 1.6, note, 60)
    for at, long, note in ((10.2, 0.4, "A4"), (10.6, 0.4, "D5"), (11, 0.45, "E5"), (11.45, 0.75, "F#5")):
        p.play(clarinet, at, long, note, 66, 0.008)
    for at, note in ((12.25, "A4"), (12.45, "D5"), (12.65, "F#5")):      # hello! HELLO!
        p.play(clarinet, at, 0.16, note, 74, 0.004)
    # (he snores)
    for at, note in ((15.9, "D3"), (16.25, "A3"), (16.6, "F#3"), (16.95, "A2")):
        p.play(tick, at, 0.4, note, 78, 0.004)
    p.play(tick, 17.9, 0.5, "D3", 80, 0.004)
    p.play(tick, 17.9, 0.5, "D4", 70, 0.004)
    return p


# how loud each is on average, in decibels under full: all soft, the raid no louder than the rest
PIECES = {"title": (title, -23), "day": (day, -25), "night": (night, -26), "raid": (raid, -25), "spell": (spell, -23), "dragon": (dragon, -22), "reveal": (reveal, -22),
          "scheme": (scheme, -24), "curse": (curse, -22), "years": (years, -25)}


def render(name):
    build, level = PIECES[name]
    with tempfile.TemporaryDirectory() as folder:
        mid, wav = pathlib.Path(folder) / "a.mid", pathlib.Path(folder) / "a.wav"
        length = build().file(mid)
        subprocess.run(["fluidsynth", "-ni", "-q", "-g", "0.5", "-r", "44100", "-o", "synth.reverb.room-size=0.75", "-o", "synth.reverb.level=0.7",
                        "-o", "synth.reverb.damp=0.35", "-F", str(wav), FONT, str(mid)], check=True)
        cut = f"atrim=start={length}:end={2 * length},asetpts=PTS-STARTPTS"
        probe = subprocess.run(["ffmpeg", "-hide_banner", "-i", str(wav), "-af", cut + ",ebur128", "-f", "null", "-"], capture_output=True, text=True).stderr
        loud = float(probe.rsplit("I:", 1)[1].split("LUFS")[0])
        subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", str(wav), "-af", f"{cut},highpass=f=35,volume={level - loud}dB",
                        "-ar", "32000", "-c:a", "libvorbis", "-q:a", "3", str(HERE / f"{name}.ogg")], check=True)
        print(name, round(length, 2), "s,", (HERE / f"{name}.ogg").stat().st_size // 1024, "KB, was", loud)


if __name__ == "__main__":
    for name in sys.argv[1:] or PIECES:
        render(name)
