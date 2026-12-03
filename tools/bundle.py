"""Builds dist/wrongworld.html - the whole game in ONE file (css, fonts, scripts, art inlined). Used for the shareable preview."""
import base64, os, re
R = os.path.join(os.path.dirname(__file__), '..'); rd = lambda p: open(os.path.join(R, p), encoding='utf-8').read()
html = rd('index.html'); css = rd('css/style.css')
for f in ('PixelOperator.ttf', 'PixelOperator-Bold.ttf'):
    b = base64.b64encode(open(os.path.join(R, 'fonts', f), 'rb').read()).decode(); css = css.replace(f'url(../fonts/{f})', f'url(data:font/ttf;base64,{b})')
html = re.sub(r'<link rel="stylesheet" href="css/style.css[^"]*">', lambda m: '<style>' + css + '</style>', html)
html = re.sub(r'<script src="(src/[^"?]+)(?:\?[^"]*)?"></script>', lambda m: '<script>' + rd(m.group(1)) + '</script>', html)
os.makedirs(os.path.join(R, 'dist'), exist_ok=True); out = os.path.join(R, 'dist', 'wrongworld.html'); open(out, 'w', encoding='utf-8').write(html); print(out, os.path.getsize(out) // 1024, 'KB')
