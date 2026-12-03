"""Side-by-side: original crop | cleaned native sprite scaled up, labelled.  python tools/compare_sheets.py -> docs/ref/compare_<sheet>.png"""
import os, json
from PIL import Image, ImageDraw
import cut_sheets as C
R = C.R
for sh, names in C.NAMES.items():
    d = f'{R}/assets/staging/{sh}'; box = json.load(open(d + '/_boxes.json')); sheet = Image.open(f'{R}/docs/ref/sheets/{sh}.png').convert('RGB')
    cols = 4 if sh.startswith('creat') or sh == 'props' else 3 if sh == 'terrain_edges' else 5; cell = 150 if sh != 'creatures_adapt' else 150; pad = 8
    rows = (len(names) + cols - 1) // cols; W = cols * (2 * cell + pad * 3); H = rows * (cell + 24 + pad)
    out = Image.new('RGB', (W, H), (36, 32, 48)); dr = ImageDraw.Draw(out)
    for k, n in enumerate(names):
        x = (k % cols) * (2 * cell + pad * 3) + pad; y = (k // cols) * (cell + 24 + pad) + 16
        b = box[n]['box']; o = sheet.crop(b); o.thumbnail((cell, cell)); out.paste(o, (x, y))
        s = Image.open(f'{d}/{n}.png'); sc = max(1, cell // max(s.size)); s2 = s.resize((s.width * sc, s.height * sc), Image.NEAREST)
        bgc = Image.new('RGBA', s2.size, (60, 90, 50, 255)); bgc.alpha_composite(s2); out.paste(bgc.convert('RGB'), (x + cell + pad, y))
        dr.text((x, y - 13), f'{n} {s.size[0]}x{s.size[1]}', fill=(240, 220, 160))
    out.save(f'{R}/docs/ref/compare_{sh}.png'); print(sh, out.size)
