"""Packs assets/sprites/*.png into assets/atlas.png and src/atlas_data.js (base64, so the game runs from file:// and Pages alike)."""
import os, glob, json, base64, io
from PIL import Image
R = os.path.join(os.path.dirname(__file__), '..'); files = sorted(glob.glob(R + '/assets/sprites/*.png'))
ims = [(os.path.basename(f)[:-4], Image.open(f).convert('RGBA')) for f in files]
W = 512; x = y = rowh = 0; frames = {}; placed = []
for n, im in sorted(ims, key=lambda t: -t[1].height):
    if x + im.width + 1 > W: x = 0; y += rowh + 1; rowh = 0
    frames[n] = [x, y, im.width, im.height]; placed.append((im, x, y)); x += im.width + 1; rowh = max(rowh, im.height)
H = y + rowh + 1; atlas = Image.new('RGBA', (W, H), (0, 0, 0, 0))
for im, px, py in placed: atlas.paste(im, (px, py))
atlas.save(R + '/assets/atlas.png'); json.dump(frames, open(R + '/assets/atlas.json', 'w'))
buf = io.BytesIO(); atlas.save(buf, 'PNG', optimize=True)
open(R + '/src/atlas_data.js', 'w').write('window.WW_ATLAS=' + json.dumps({'png': 'data:image/png;base64,' + base64.b64encode(buf.getvalue()).decode(), 'frames': frames}) + ';\n')
print(len(frames), 'sprites', atlas.size, os.path.getsize(R + '/assets/atlas.png') // 1024, 'KB')
