"""Shrinks a Godot web export so it can be hosted: gzips the engine and unpacks it in the page.

    godot --headless --path godot --export-release Web <dir>/index.html
    python3 godot/tools_web.py <dir>
"""
import gzip, pathlib, sys

out = pathlib.Path(sys.argv[1])
wasm = out / "index.wasm"
(out / "index.wasm.gz").write_bytes(gzip.compress(wasm.read_bytes(), 9))
wasm.unlink()

SHIM = """<meta name="claude:search" content="Godot build of Don't Wake Him, a first-person incremental cleaning game. Pull, rake or wash cursed moss off a huge sleeping stone giant and feed it to cauldrons to buy better tools, in a mountain valley. Stylised 3D, early version.">
<script>
// The engine is stored gzipped; unpack it as Godot asks for it.
const realFetch = window.fetch.bind(window);
window.fetch = async (url, options) => {
  if (!String(url).endsWith('index.wasm')) return realFetch(url, options);
  const packed = await realFetch(url + '.gz', options);
  if (!packed.ok) return packed;
  return new Response(packed.body.pipeThrough(new DecompressionStream('gzip')),
    {headers: {'Content-Type': 'application/wasm'}});
};
</script>
"""
page = out / "index.html"
html = page.read_text()
assert "</title>" in html
page.write_text(html.replace("</title>", "</title>\n" + SHIM, 1))
