"""Animals (hand-pixelled, 4-frame walk cycles) and law icons. Run after make_art.py."""
import os, math
from PIL import Image, ImageDraw
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'sprites')
def hx(h): h = h.lstrip('#'); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
def save(n, im): im.save(os.path.join(OUT, n + '.png'))
def build(w, h, body, pal, legs_fn, frames=4):
    for f in range(frames):
        im = Image.new('RGBA', (w, h), (0, 0, 0, 0)); px = im.load()
        for y, row in enumerate(body):
            for x, ch in enumerate(row):
                if ch != '.': px[x, y] = hx(pal[ch]) + (255,)
        for (x, y, ch) in legs_fn(f):
            if 0 <= x < w and 0 <= y < h: px[x, y] = hx(pal[ch]) + (255,)
        yield f, im
HP = dict(d='#2e1d10', b='#6a4527', l='#9c7343', w='#d8bd8e', e='#0a0503', k='#cdb98a', n='#241610', t='#8b5e34')
HB = ["..........k.k",
      "..........kdk.",
      "...........dbd",
      "..bbbbb...dbed",
      ".bblllbbbbbbbn",
      ".bbllllbbbbbb.",
      ".bwwllbbbbbbb.",
      "..wwwwwwbbb..."]
HB = [r[:13].ljust(13, '.') for r in HB]
def hlegs(f):
    off = [(2, 4, 8, 10), (3, 5, 7, 9), (2, 4, 8, 10), (1, 3, 9, 11)][f]; lift = [0, 1, 0, 1][f]; out = []
    for i, x in enumerate(off):
        top = 8; ln = 3 if (i % 2 == f % 2 and lift) is False else 2
        for j in range(3 - (1 if (lift and ((i + f) % 2 == 0)) else 0)): out.append((x, top + j, 'd'))
    out += [(0, 4, 't'), (0, 5, 'd')] if f % 2 == 0 else [(0, 3, 't'), (0, 4, 'd')]      # tail flick
    return out
for f, im in build(13, 11, HB, HP, hlegs): save(f'a_herb_{f}', im)
PP = dict(d='#1f1d26', g='#3b3946', h='#6a6781', r='#e0402a', t='#eee8d8', n='#0c0b10', w='#9a97ad')
PB = ["...........g.g.",
      "..........gdgdg",
      "....gggg.gghhgg",
      "..ggghhggggwhrn",
      ".gghhhggggggwtn",
      ".gdghggggggggg.",
      "..dgggggggggg..",
      "...dgggggddd..."]
PB = [r[:15].ljust(15, '.') for r in PB]
def plegs(f):
    off = [(3, 5, 9, 11), (4, 6, 8, 10), (3, 5, 9, 11), (2, 4, 10, 12)][f]; out = []
    for i, x in enumerate(off):
        n = 3 - (1 if (i + f) % 2 == 0 and f % 2 else 0)
        for j in range(n): out.append((x, 8 + j, 'd'))
    out += [(0, 4, 'g'), (1, 4, 'g'), (0, 5, 'd')] if f % 2 else [(0, 5, 'g'), (1, 5, 'g'), (0, 6, 'd')]
    return out
for f, im in build(15, 11, PB, PP, plegs): save(f'a_pred_{f}', im)
CP = dict(a='#1b0f3a', b='#2e1a63', c='#4d2c9a', d='#7a4fd8', e='#b08cff', f='#efe6ff', g='#7fffe0', h='#5a3fb0')
CB = ["....ee....",
      "...edde...",
      "..edfdce..",
      ".eddddcce.",
      ".edgddgce.",
      ".eddddccb.",
      "..ecccbb..",
      "..ebcbbb.."]
def clegs(f):
    out = []; a = [(2, 4), (2, 5), (3, 5), (2, 4)][f]; b = [(6, 7), (7, 7), (6, 6), (7, 7)][f]
    for x in a: out += [(x, 8, 'b'), (x, 9, 'a')]
    for x in b: out += [(x, 8, 'b'), (x, 9 if f % 2 == 0 else 8, 'a')]
    if f in (1, 3): out += [(0, 3, 'e'), (9, 5, 'd')]
    return out
for f, im in build(10, 11, CB, CP, clegs): save(f'a_crys_{f}', im)

# ------------------------------------------------------------------ law icons 16x16 (brass / parchment / accent)
BR = hx('#b08d4a'); PA = hx('#e3d3a8'); DK = hx('#161018')
def icon(name, fn):
    im = Image.new('RGBA', (16, 16), (0, 0, 0, 0)); d = ImageDraw.Draw(im); fn(d, im); save('i_' + name, im)
def moon(d, im):
    d.ellipse([3, 2, 12, 11], fill=PA); d.ellipse([6, 1, 14, 9], fill=(0, 0, 0, 0)); im.putpixel((12, 11), hx('#9fb4ff') + (255,)); im.putpixel((13, 4), PA + (255,)); im.putpixel((11, 13), PA + (255,)); im.putpixel((2, 13), hx('#9fb4ff') + (255,))
def inverse(d, im):
    d.ellipse([2, 2, 13, 13], fill=hx('#2a2236')); d.ellipse([2, 2, 13, 13], outline=hx('#6a5a88'))
    d.line([8, 13, 8, 7], fill=hx('#4fa047')); d.polygon([(8, 8), (12, 5), (12, 8)], fill=hx('#7bc95e')); d.polygon([(8, 10), (4, 7), (4, 10)], fill=hx('#4fa047'))
def birth(d, im):
    d.polygon([(8, 1), (12, 8), (11, 13), (5, 13), (4, 8)], fill=hx('#e2561a')); d.polygon([(8, 5), (10, 9), (9, 12), (7, 12), (6, 9)], fill=hx('#ffd25e'))
    d.line([8, 15, 8, 12], fill=hx('#4fa047')); d.point([(6, 13), (10, 13)], fill=hx('#7bc95e'))
def fever(d, im):
    d.ellipse([2, 1, 11, 9], fill=hx('#2d7a3c')); d.ellipse([3, 2, 7, 5], fill=hx('#47a44f')); d.rectangle([6, 9, 7, 14], fill=hx('#62432c'))
    d.rectangle([13, 2, 14, 11], fill=PA); d.ellipse([12, 10, 15, 14], fill=hx('#d23a2a')); d.line([13, 6, 14, 6], fill=hx('#d23a2a')); d.line([13, 4, 14, 4], fill=hx('#d23a2a'))
def spont(d, im):
    d.polygon([(9, 0), (3, 9), (7, 9), (5, 15), (13, 6), (8, 6), (11, 0)], fill=hx('#ffb02e')); d.polygon([(9, 2), (6, 8), (9, 8), (7, 12), (11, 6), (8, 6)], fill=hx('#fff0a8'))
def crystal(d, im):
    d.polygon([(8, 1), (12, 6), (11, 14), (5, 14), (4, 6)], fill=hx('#7a4fd8')); d.polygon([(8, 1), (4, 6), (5, 14), (8, 14)], fill=hx('#b08cff')); d.line([8, 1, 8, 14], fill=hx('#4a2a96'))
    d.rectangle([3, 9, 12, 9], fill=PA) if False else None; d.line([6, 8, 10, 12], fill=PA); d.line([10, 8, 6, 12], fill=PA)
def stone(d, im):
    d.polygon([(8, 2), (13, 7), (12, 14), (4, 14), (3, 7)], fill=hx('#4a2a96')); d.polygon([(8, 2), (3, 7), (4, 14), (8, 14)], fill=hx('#7a4fd8'))
    d.ellipse([6, 7, 10, 10], fill=hx('#e9deff')); d.rectangle([8, 8, 9, 9], fill=hx('#7fffe0'))
def hunger(d, im):
    d.polygon([(1, 7), (8, 1), (15, 7), (14, 8), (8, 5), (2, 8)], fill=PA); d.polygon([(1, 9), (8, 15), (15, 9), (14, 8), (8, 11), (2, 8)], fill=PA)
    for x in (3, 6, 9, 12): d.polygon([(x, 8), (x + 1, 8), (x, 6)], fill=hx('#d23a2a')); d.polygon([(x, 8), (x + 1, 8), (x + 1, 10)], fill=hx('#d23a2a'))
def immortal(d, im):
    d.polygon([(3, 1), (13, 1), (8, 8)], fill=hx('#6aa0c8')); d.polygon([(3, 15), (13, 15), (8, 8)], fill=PA); d.line([3, 1, 13, 1], fill=BR); d.line([3, 15, 13, 15], fill=BR)
    d.point([(8, 12), (7, 13), (9, 13)], fill=hx('#2a2236'))
def evolve(d, im):
    for y in range(16):
        x1 = 8 + int(round(4.5 * math.sin(y * 0.55))); x2 = 8 - int(round(4.5 * math.sin(y * 0.55)))
        d.point([(x1, y)], fill=hx('#7bc95e')); d.point([(x2, y)], fill=hx('#7fd0e8'))
        if y % 3 == 0: d.line([min(x1, x2), y, max(x1, x2), y], fill=PA)
def blood(d, im):
    d.ellipse([1, 1, 11, 6], fill=hx('#6a6781')); d.ellipse([5, 0, 14, 6], fill=hx('#8a87a0'))
    for x, y in ((3, 9), (7, 8), (11, 9)): d.polygon([(x, y), (x - 1, y + 3), (x + 1, y + 3)], fill=hx('#c4202a')); d.point([(x, y + 4)], fill=hx('#8a1020'))
def frozen(d, im):
    d.ellipse([4, 4, 11, 11], fill=hx('#cfe9f5'))
    for a in range(6):
        t = a * math.pi / 3; d.line([8, 8, 8 + int(round(7 * math.cos(t))), 8 + int(round(7 * math.sin(t)))], fill=hx('#7fd0e8'))
    d.ellipse([6, 6, 9, 9], fill=hx('#ffffff'))
def lock(d, im):
    d.rectangle([3, 7, 12, 14], fill=hx('#5a4a2a')); d.rectangle([3, 7, 12, 8], fill=BR); d.arc([4, 1, 11, 10], 180, 360, fill=BR); d.line([4, 5, 4, 7], fill=BR); d.line([11, 5, 11, 7], fill=BR); d.rectangle([7, 10, 8, 12], fill=DK)
for n, f in (('night', moon), ('inverse', inverse), ('birth', birth), ('fever', fever), ('spont', spont), ('crystal', crystal), ('stone', stone), ('hunger', hunger), ('immortal', immortal), ('evolve', evolve), ('blood', blood), ('frozen', frozen), ('lock', lock)): icon('law_' + n if n != 'lock' else 'lock', f)
