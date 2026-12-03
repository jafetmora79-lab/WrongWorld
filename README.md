# WRONG WORLD

An experimental god-game sandbox. You cannot touch the world. You can only change **the laws it lives by**, and watch what follows.

**Play:** open `index.html` (works from `file://`, no server, no dependencies), or the single-file build `dist/wrongworld.html`.

## What is in the prototype
- Procedural 128x128 world from a seed: ocean, rivers, grassland, forest, sand, mountains, plants, herbivores, predators. It runs by itself: predator and prey oscillate, forests spread and thin, rain and a day/night cycle drive the climate.
- Every tile carries temperature, moisture, fertility, vegetation, fire, minerals (plus crystal, snow, ash). Organisms are lightweight agents with energy, age, preferred temperature, tolerance, speed; they move, eat, breed, adapt and die. A spatial hash keeps neighbour queries cheap.
- **12 laws**, each independently toggleable. A law only changes a rule on shared properties; it never scripts an outcome:
  Eternal Night, Inverse Photosynthesis, Burning Birth, Fever Forest, Spontaneous Combustion, Crystal Death, Living Stone, Endless Hunger, Immortality, Accelerated Evolution, Blood Rain, Frozen Sun.
- **Emergence you can reproduce** (seed `WRONG-1`): Fever Forest + Spontaneous Combustion + Burning Birth gives recurring forest fires that never settle; Crystal Death + Living Stone gives a self-growing crystal ecosystem; Inverse Photosynthesis + Frozen Sun lets plants grow in the warm night while the day freezes the rivers.
- **Discovery journal**: 12 phenomena detected from the simulation's own counters. Six laws start unlocked; discoveries unlock the rest. `DEV UNLOCK` opens everything.
- Controls: laws, pause/resume, 1x/2x/5x/10x, drag to pan, wheel/+/- to zoom, WASD/arrows, click a tile or creature to inspect, seed box + NEW WORLD / RANDOM, minimap, population and environment graphs, FPS / tick rate / organism counter.
- A 30-second introduction demonstrates three laws interacting; replay it with `DEMO`.

## Layout
`src/rng.js` seeded noise - `worldgen.js` terrain/rivers/climate - `laws.js` the 12 laws - `sim.js` ecosystem + law rules (pure, runs in Node) - `discoveries.js` - `render.js` sprite compositing, organic terrain transitions, lighting, weather - `main.js` UI and loop (fixed-rate simulation, free-running render).
`assets/sprites/*.png` art, packed by `tools/pack_atlas.py`; exact list for artists in `docs/ASSET_LIST.md`. Font: Pixel Operator (CC0, `fonts/LICENSE.txt`).

## Architecture (jam build)
Simulation runs in a Web Worker (`src/simworker.js`, fixed 20 ticks/s x speed) and posts typed-array snapshots; `src/simclient.js` mirrors them into the page's world object. If a Worker can't start (some `file://` setups, or `?noworker=1`) the same sim steps in the page. Rendering is WebGL2 (`src/gl.js`: instanced quads, one atlas, one terrain texture, about 4 draw calls a frame) with the Canvas2D painter as automatic fallback (`?canvas=1` forces it). The HUD shows FPS and p95 frame time.

## Tools
```
node tools/sim_test.js [seed] [natural|flame|crystal|night|inv|frozen|frozeninv|nif|imm|hungry|blood|disc]   # headless ecosystem / law / discovery checks
node tools/demo_test.js                                                                                    # plays the intro in a browser
python3 tools/make_art.py && python3 tools/make_art2.py && python3 tools/pack_atlas.py                    # regenerate placeholder art + atlas
python3 tools/bundle.py                                                                                    # single-file build
```
Simulation cost is about 0.8 ms per tick (20 ticks/s at 1x, so 10x costs roughly a sixth of a frame budget).

## Known limits (prototype)
Art is a generated placeholder set, good enough to read, not final. No audio. Terrain never changes shape (laws change climate and life, not geography). Mobile/touch is basic (drag to pan).
