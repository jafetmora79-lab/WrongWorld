/* simworker.js - runs the simulation on a fixed tick off the main thread and posts typed-array snapshots.
 * Static terrain layers are generated identically on both sides (deterministic seed), so only dynamic layers travel. */
importScripts('rng.js?v=dec9', 'laws.js?v=dec9', 'worldgen.js?v=dec9', 'evolve.js?v=dec9', 'sim.js?v=dec9', 'discoveries.js?v=dec9');
const WW = self.WW;
const TILE = ['fertility', 'veg', 'tree', 'temp', 'moisture', 'fire', 'burnt', 'charTree', 'burnCount', 'treeCnt', 'crystal', 'snow', 'mineral', 'bones', 'flood', 'bld', 'bldL'];
const ORG = ['x', 'y', 'sp', 'en', 'age', 'max', 'opt', 'tol', 'spd', 'ang', 'tm', 'cd', 'mode', 'gen', 'lin', 'size', 'skin', 'bt', 'alive', 'id'];
let w = null, epoch = 0, speed = 1, paused = false, acc = 0, last = 0, lastPost = 0, lastTile = 0, found = {}, tpsC = 0, tpsT = 0, tps = 0, stepMs = 0;

function drainEvents() { const e = w.speciesEvents; if (!e || !e.length) return []; const out = e.map(x => ({ type: x.type, id: x.s.id, parent: x.parent ? x.parent.id : -1, tick: w.tick })); e.length = 0; return out; }
function post(withTiles) {
  const o = w.o, tr = [], msg = {
    t: 'snap', epoch, tick: w.tick, sun: w.sun, rain: w.rain, rainTarget: w.rainTarget, stormLeft: w.stormLeft, rainTimer: w.rainTimer, cnt: w.cnt, deaths: w.deaths, ev: w.ev, histN: w.histN,
    species: w.species, spEv: drainEvents(), bio: w.bio ? JSON.parse(JSON.stringify(w.bio)) : null, law: w.law, immAt: w.immAt, tps, stepMs, hw: o.hw, nextId: o.nextId, org: {}, hist: {}, tiles: null
  };
  for (const k of ORG) { const a = o[k].slice(0, o.hw); msg.org[k] = a; tr.push(a.buffer); }
  for (const k in w.hist) { const a = w.hist[k].slice(); msg.hist[k] = a; tr.push(a.buffer); }
  if (withTiles) { msg.tiles = {}; for (const k of TILE) { const a = w[k].slice(); msg.tiles[k] = a; tr.push(a.buffer); } }
  postMessage(msg, tr);
}

onmessage = e => {
  const m = e.data;
  if (m.t === 'new') { epoch = m.epoch; w = WW.createWorld(m.seed); found = Object.assign({}, m.found); acc = 0; last = performance.now(); post(true); }
  else if (!w) return;
  else if (m.t === 'law') { w.law[m.id] = m.v; if (m.v && m.id === 'immortal') w.immAt = w.tick; }
  else if (m.t === 'lawS') w.lawS[m.id] = m.v;
  else if (m.t === 'event') WW.disaster(w, m.type, m.arg);
  else if (m.t === 'follow') WW.follow(w, m.id);
  else if (m.t === 'reseed') WW.reseed(w);
  else if (m.t === 'speed') speed = m.v;
  else if (m.t === 'pause') paused = m.v;
  else if (m.t === 'found') Object.assign(found, m.found);
};

setInterval(() => {
  if (!w) return;
  const now = performance.now(), dt = Math.min(0.1, (now - last) / 1000); last = now;
  if (!paused) {
    acc += dt * WW.TPS * speed; const n = Math.min(Math.floor(acc), 40); acc -= Math.floor(acc); if (acc > 1) acc = 0;
    const t0 = performance.now();
    for (let i = 0; i < n; i++) {
      WW.step(w); tpsC++;
      if (w.tick % 20 === 0) { const f = WW.checkDiscoveries(w, found); if (f.length) { for (const d of f) found[d.id] = true; postMessage({ t: 'disc', epoch, ids: f.map(d => d.id), tick: w.tick, laws: WW.LAWS.filter(l => w.law[l.id]).map(l => l.name) }); } }
      if (performance.now() - t0 > 11) break;
    }
    stepMs = n ? (performance.now() - t0) / Math.max(1, n) : stepMs;
  }
  tpsT += dt; if (tpsT >= 0.5) { tps = Math.round(tpsC / tpsT); tpsC = 0; tpsT = 0; }
  if (now - lastPost >= 50) { const tiles = now - lastTile >= 100; lastPost = now; if (tiles) lastTile = now; post(tiles); }
}, 8);
