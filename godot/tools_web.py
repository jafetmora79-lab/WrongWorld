"""Gets a Godot web export ready to be hosted where no file may be over 32 MB: gzips the engine
and the game's data, and cuts the data in two; the page joins and unpacks them as they load.

    godot --headless --path godot --export-release Web <dir>/index.html
    python3 godot/tools_web.py <dir>
"""
import gzip, pathlib, sys
from PIL import Image

out = pathlib.Path(sys.argv[1])
wasm = out / "index.wasm"
(out / "index.wasm.gz").write_bytes(gzip.compress(wasm.read_bytes(), 9))
wasm.unlink()
pack = gzip.compress((out / "index.pck").read_bytes(), 9)
half = len(pack) // 2
(out / "index1.pck").write_bytes(pack[:half])
(out / "index2.pck").write_bytes(pack[half:])
(out / "index.pck").unlink()

SHIM = r"""<meta name="claude:search" content="Godot build of A Giant Mess, a first-person incremental cleaning game. Pull, rake or wash cursed moss off a huge sleeping stone giant and feed it to cauldrons to buy better tools, in a mountain valley. Stylised 3D, early version.">
<script>
// The engine and the data are stored gzipped, the data in two halves; put them right as Godot asks for them.
const realFetch = window.fetch.bind(window);
window.fetch = async (url, options) => {
  if (String(url).endsWith('index.pck')) {
    const halves = await Promise.all([1, 2].map(n => realFetch(String(url).replace(/index\.pck$/, 'index' + n + '.pck'), options)));
    const bad = halves.find(h => !h.ok);
    if (bad) return bad;
    const joined = new ReadableStream({
      async start(out) {
        try {
          for (const half of halves) {
            const reader = half.body.getReader();
            for (let next = await reader.read(); !next.done; next = await reader.read()) out.enqueue(next.value);
          }
          out.close();
        } catch (error) { out.error(error); }
      }});
    return new Response(joined.pipeThrough(new DecompressionStream('gzip')), {headers: {'Content-Type': 'application/octet-stream'}});
  }
  if (!String(url).endsWith('index.wasm')) return realFetch(url, options);
  const packed = await realFetch(url + '.gz', options);
  if (!packed.ok) return packed;
  return new Response(packed.body.pipeThrough(new DecompressionStream('gzip')),
    {headers: {'Content-Type': 'application/wasm'}});
};
</script>
"""
# The loading screen: the valley, a bar that fills, and something to read meanwhile.
LOADER = r"""<style>
#status { background: #120e14; }
#status-splash.fullsize--true { object-fit: cover; }
@media (max-aspect-ratio: 1/1) { #status-splash.fullsize--true { inset: auto; top: 0; left: -42.5vw; width: 185vw; max-width: none; height: 104vw; -webkit-mask-image: linear-gradient(#000 75%, #0000); mask-image: linear-gradient(#000 75%, #0000); } }
#status-progress { appearance: none; -webkit-appearance: none; bottom: 15%; width: min(520px, 70%); height: 20px; border: 3px solid #e8b054; border-radius: 14px; background: #2a1c12; overflow: hidden; box-shadow: 0 0 0 3px #5c3616, 0 8px 24px #0009; }
#status-progress::-webkit-progress-bar { background: #2a1c12; }
#status-progress::-webkit-progress-value { background: linear-gradient(#c4ea5c, #5e9a26); border-radius: 0 9px 9px 0; transition: width .25s; }
#status-progress::-moz-progress-bar { background: linear-gradient(#c4ea5c, #5e9a26); }
#loading-words, #loading-tip { position: absolute; left: 6%; right: 6%; text-align: center; font-family: ui-rounded, "Nunito", "Segoe UI", system-ui, sans-serif; color: #fff6e0; text-shadow: 0 2px 6px #000b; }
#loading-words { bottom: calc(15% + 38px); font-weight: 800; font-size: 20px; }
#loading-tip { bottom: 7%; font-size: 17px; color: #e6d9bd; transition: opacity .4s; }
</style>
<script>
addEventListener('DOMContentLoaded', () => {
  const status = document.getElementById('status'), bar = document.getElementById('status-progress');
  if (!status || !bar) return;
  const words = document.createElement('div'), tip = document.createElement('div');
  words.id = 'loading-words'; tip.id = 'loading-tip';
  status.append(words, tip);
  const tips = ['He is not asleep on purpose. Be gentle.', 'Moss goes in your bag, the bag goes in the cauldron, and the cauldron gives you magic.',
    'Clean a whole side and the wizard can turn it over.', 'Lost? Hold H and the game shows you what is left.', 'Osric Pim lost sixteen things. Not all of them are on the giant.',
    'Bodkin has a cat. She allows one hand at a time.', 'With sticky boots, just walk into his stone.', 'A moss clump with eyes is full of magic. Hit it three times.'];
  let at = Math.floor(Math.random() * tips.length);
  tip.textContent = tips[at];
  const turn = setInterval(() => { tip.style.opacity = 0; setTimeout(() => { tip.textContent = tips[at = (at + 1) % tips.length]; tip.style.opacity = 1; }, 400); }, 5000);
  const look = setInterval(() => {
    if (!status.isConnected) { clearInterval(look); clearInterval(turn); return; }
    const notice = document.getElementById('status-notice').style.display === 'block';
    words.style.display = tip.style.display = notice ? 'none' : 'block';
    const share = bar.hasAttribute('value') && bar.max > 0 ? bar.value / bar.max : 0;
    words.textContent = share > 0.995 ? 'Growing the moss\u2026' : 'Loading  ' + Math.floor(share * 100) + '%';
  }, 100);
});
</script>
"""
picture = Image.open(pathlib.Path(__file__).parent / "assets" / "hud" / "loading.png").convert("RGB")
picture.save(out / "loading.jpg", quality=86, optimize=True, progressive=True)
(out / "index.png").unlink(missing_ok=True)

page = out / "index.html"
html = page.read_text()
assert 'src="index.png"' in html
html = html.replace('src="index.png"', 'src="loading.jpg"').replace("</head>", LOADER + "</head>", 1)
assert "</title>" in html
page.write_text(html.replace("</title>", "</title>\n" + SHIM, 1))
