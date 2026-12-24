"""Gets a Godot web export ready to be hosted where no file may be over 32 MB: gzips the engine
and the game's data, and cuts the data in two; the page joins and unpacks them as they load.

    godot --headless --path godot --export-release Web <dir>/index.html
    python3 godot/tools_web.py <dir>
"""
import gzip, pathlib, sys

out = pathlib.Path(sys.argv[1])
wasm = out / "index.wasm"
(out / "index.wasm.gz").write_bytes(gzip.compress(wasm.read_bytes(), 9))
wasm.unlink()
pack = gzip.compress((out / "index.pck").read_bytes(), 9)
half = len(pack) // 2
(out / "index1.pck").write_bytes(pack[:half])
(out / "index2.pck").write_bytes(pack[half:])
(out / "index.pck").unlink()

SHIM = r"""<meta name="claude:search" content="Godot build of Don't Wake Him, a first-person incremental cleaning game. Pull, rake or wash cursed moss off a huge sleeping stone giant and feed it to cauldrons to buy better tools, in a mountain valley. Stylised 3D, early version.">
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
page = out / "index.html"
html = page.read_text()
assert "</title>" in html
page.write_text(html.replace("</title>", "</title>\n" + SHIM, 1))
