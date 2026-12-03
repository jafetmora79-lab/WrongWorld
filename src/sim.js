/* sim.js - the living world. Cellular tile rules (typed arrays) + lightweight agents with a spatial hash.
 * LAWS DO NOT DRAW OR SCRIPT OUTCOMES. Each law changes a rule applied to shared properties; phenomena emerge from their interplay:
 *   temperature <- base climate + sun (or -sun) + trees (Fever Forest) + fire
 *   ignition    <- temperature above threshold (Spontaneous Combustion) | fire spread via fuel (vegetation, trees) & dryness
 *   regrowth    <- fire ending (Burning Birth) -> trees -> heat -> ignition ...
 *   crystal     <- deaths (Crystal Death) -> deposits -> new organisms (Living Stone) -> deaths ...                          */
(function (G) {
  const WW = G.WW = G.WW || {}, N = 128, NN = N * N, T = WW.T, SP = { HERB: 0, PRED: 1, CRYS: 2 };
  WW.SP = SP; WW.TPS = 20; const EGG_T = WW.EGG_T = 180; const PBR = (typeof process !== 'undefined' && process.env && process.env.PBR ? process.env.PBR.split(',').map(Number) : [260, 700, 38, 10.5, 11, 0.0065, 9]); const BASEMUT = +(typeof process !== 'undefined' && process.env && process.env.BASEMUT) || 1.5, DRIFT = +(typeof process !== 'undefined' && process.env && process.env.DRIFT) || 0.15;                                 // simulation ticks per second at 1x
  const MAXO = 2600, CAP = [250, 60, 60], DAY = 480, IGN = 40, SERIES = ['herb', 'pred', 'crys', 'veg', 'fire', 'crystal'], HIST = 240;
  const clamp = (v, a, b) => v < a ? a : v > b ? b : v, TAU = Math.PI * 2;
  const isWaterT = t => t === T.DEEP || t === T.SHALLOW || t === T.RIVER;

  WW.createWorld = function (seed) {
    const g = WW.generate(seed), R = WW.mulberry(WW.hashSeed(seed + '#sim')), rnd = R;
    const w = Object.assign({}, g, { rnd, tick: 0, law: {}, sun: 1, rain: 0, rainTarget: 0, rainTimer: 300 + (R() * 200 | 0), stormLeft: 0 });
    for (const l of WW.LAWS) w.law[l.id] = false;
    w.temp = Float32Array.from(g.base); w.moisture = Float32Array.from(g.moisture0);
    w.fire = new Float32Array(NN); w.burnt = new Float32Array(NN); w.crystal = new Float32Array(NN); w.snow = new Float32Array(NN);
    w.bld = new Uint8Array(NN); w.bldL = new Uint16Array(NN); w.bldN = 0; w.bones = new Float32Array(NN); w.flood = new Float32Array(NN); w.flv = 0; w.lawS = {}; w.tempBias = 0; w.tempBiasEnd = 0; { const t = WW.parseSeed(seed).type; if (t === 'frostland') { w.tempBias = -7; w.tempBiasEnd = 1e9; } else if (t === 'badlands') { w.tempBias = 6; w.tempBiasEnd = 1e9; } } w.charTree = new Uint8Array(NN); w.burnCount = new Uint8Array(NN); w.treeCnt = new Uint8Array(NN); w.treeDirty = true;
    w.isWater = new Uint8Array(NN); for (let i = 0; i < NN; i++) w.isWater[i] = isWaterT(g.terrain[i]) ? 1 : 0;
    { const wt = WW.parseSeed(seed).type; w.wtype = wt; w.fireK = wt === 'badlands' ? 2.2 : 1; w.isl = new Uint8Array(NN); w.nIsl = 0;   // island labels (connected land) for allopatric speciation
      if (wt === 'archipelago') { const qu = new Int32Array(NN); for (let s0 = 0; s0 < NN; s0++) { if (w.isWater[s0] || w.isl[s0] || w.nIsl >= 60) continue; const id = ++w.nIsl; let qh = 0, qt = 0; qu[qt++] = s0; w.isl[s0] = id; while (qh < qt) { const i = qu[qh++], x = i % N; for (const j of [x > 0 ? i - 1 : -1, x < N - 1 ? i + 1 : -1, i - N, i + N]) if (j >= 0 && j < NN && !w.isWater[j] && !w.isl[j]) { w.isl[j] = id; qu[qt++] = j; } } if (qt < 90) { for (let k = 0; k < qt; k++) w.isl[qu[k]] = 255; w.nIsl--; } }
        for (let i = 0; i < NN; i++) if (w.isl[i] === 255) w.isl[i] = 0; { let m = 0; const map = {}; for (let i = 0; i < NN; i++) if (w.isl[i]) { if (!map[w.isl[i]]) map[w.isl[i]] = ++m; w.isl[i] = map[w.isl[i]]; } w.nIsl = m; }
        w.islDrift = []; for (let k = 0; k <= w.nIsl; k++) { const d = [R() * 2 - 1, R() * 2 - 1, R() * 2 - 1, R() * 2 - 1], L = Math.hypot(d[0], d[1], d[2], d[3]) || 1; w.islDrift.push(d.map(v => v / L)); } }
      if (wt === 'frostland') { for (let i = 0; i < NN; i++) if (!w.isWater[i] && g.terrain[i] !== T.ROCK) w.snow[i] = 0.65; }
      else if (wt === 'highlands') { for (let i = 0; i < NN; i++) if (!w.isWater[i]) w.isl[i] = g.base[i] < 2 ? 3 : g.base[i] < 8 ? 2 : 1; w.nIsl = 3; for (let i = 0; i < NN; i++) if (!w.isWater[i] && g.base[i] < -1) w.snow[i] = Math.min(0.85, 0.35 + (-1 - g.base[i]) * 0.06); }
      else if (wt === 'badlands') { for (let i = 0; i < NN; i++) if (!w.isWater[i]) { { const x = i % N, y = (i / N) | 0; if (Math.sin(x * 0.21 + 1) + Math.sin(y * 0.17 + x * 0.05) + Math.sin((x + y) * 0.11) > -0.5) w.burnt[i] = 0.9; } w.veg[i] *= 0.45; if (w.tree[i] && R() < 0.55) w.tree[i] = 0; w.moisture0[i] *= 0.6; w.moisture[i] *= 0.55; } w.treeDirty = true; } }
    w.sun = daylight(w); w.tick = DAY / 4;                       // start in bright morning
    // organisms (structure of arrays)
    const o = w.o = { x: new Float32Array(MAXO), y: new Float32Array(MAXO), sp: new Uint8Array(MAXO), en: new Float32Array(MAXO), age: new Float32Array(MAXO), max: new Float32Array(MAXO),
      opt: new Float32Array(MAXO), tol: new Float32Array(MAXO), spd: new Float32Array(MAXO), ang: new Float32Array(MAXO), tm: new Int16Array(MAXO), cd: new Int16Array(MAXO), mode: new Uint8Array(MAXO),
      gen: new Uint16Array(MAXO), lin: new Uint16Array(MAXO), size: new Float32Array(MAXO), skin: new Uint8Array(MAXO), bt: new Uint8Array(MAXO), alive: new Uint8Array(MAXO), id: new Uint32Array(MAXO), hw: 0, free: [], nextId: 1 };
    w.cnt = [0, 0, 0]; w.deaths = { age: 0, starve: 0, heat: 0, fire: 0, predation: 0, plague: 0, drown: 0 };
    w.ev = { regrow: 0, reignite: 0, ignitions: 0, genesis: 0, births: [0, 0, 0], adapt: 0, fireTiles: 0 };
    w.hist = {}; for (const s of SERIES) w.hist[s] = new Float32Array(HIST); w.histN = 0;
    // spatial hash: 16x16 cells of 8 tiles
    w.gHead = new Int32Array(256).fill(-1); w.gNext = new Int32Array(MAXO);
    w.startVeg = avgVeg(w);
    // initial population
    const land = []; for (let i = 0; i < NN; i++) if (g.terrain[i] === T.GRASS && g.veg[i] > 0.35) land.push(i);
    for (let k = 0; k < 170 && land.length; k++) { const i = land[(R() * land.length) | 0]; spawn(w, SP.HERB, (i % N) + R(), ((i / N) | 0) + R(), 4 + R() * 3, (R() * 200) | 0, null); }
    for (let k = 0; k < 26 && land.length; k++) { const i = land[(R() * land.length) | 0]; spawn(w, SP.PRED, (i % N) + R(), ((i / N) | 0) + R(), 6 + R() * 3, (R() * 200) | 0, null); }
    w.popStart = w.cnt[0] + w.cnt[1] + w.cnt[2];
    w.dark = { ticks: 0 }; w.track = {}; w.disc = {};
    return w;
  };

  const S = (w, id) => (w.lawS && w.lawS[id]) || 1;
  function daylight(w) { if (w.law.night) return 0; return clamp(0.5 + 0.75 * Math.sin(TAU * w.tick / DAY) - (w.law.longnight ? 0.4 * S(w, 'longnight') : 0), 0, 1); }
  function avgVeg(w) { let s = 0, n = 0; for (let i = 0; i < NN; i++) { const t = w.terrain[i]; if (t === T.GRASS) { s += w.veg[i]; n++; } } return n ? s / n : 0; }
  WW.avgVeg = avgVeg;

  /* ---- follow cam biography: the sim keeps a short life log for ONE organism (w.followId) and ships it with the snapshot ---- */
  const dayOf = (w, t) => Math.max(1, ((t / DAY) | 0) + 1);
  function bioLine(w, key, txt, inc) { const b = w.bio; if (!b) return; let L = key && b.refs[key]; if (!L) { L = { day: dayOf(w, w.tick), txt: '' }; b.lines.push(L); if (key) b.refs[key] = L; if (b.lines.length > 60) b.lines.shift(); } L.txt = txt; }
  const BUILDMUT = 0.004, BLD_MAX = 40, BLD_LIFE = 3600;
  /* builders: a rare heritable trait. What a builder leaves depends on where it stands: a dam by water, a nest by trees, a spire on crystal ground, otherwise a stone mound. They weather away. */
  function buildStep(w) {
    const o = w.o, r = w.rnd;
    for (let i = 0; i < NN; i++) if (w.bldL[i] > 0 && --w.bldL[i] === 0) { w.bld[i] = 0; w.bldN--; }
    for (let i = 0; i < o.hw; i++) {
      if (!o.alive[i] || !o.bt[i] || o.sp[i] !== SP.HERB || (o.gen[i] > 0 && o.age[i] < WW.EGG_T) || o.mode[i] > 1 || w.bldN >= BLD_MAX || o.en[i] < 5 || r() > 0.2) continue;
      const tx = o.x[i] | 0, ty = o.y[i] | 0; if (tx < 2 || ty < 2 || tx >= N - 2 || ty >= N - 2) continue; const t = ty * N + tx; if (w.isWater[t] || w.bld[t] || w.tree[t] || w.fire[t] > 0.1) continue;
      let water = false, tree = false; for (let dy = -2; dy <= 2; dy++) for (let dx = -2; dx <= 2; dx++) { const j = t + dy * N + dx; if (w.isWater[j]) water = true; if (w.tree[j]) tree = true; }
      const kind = w.crystal[t] > 0.4 ? 4 : water ? 2 : tree ? 3 : 1;
      let near = false; for (let dy = -1; dy <= 1 && !near; dy++) for (let dx = -1; dx <= 1; dx++) if (w.bld[t + dy * N + dx]) { near = true; break; }
      if (near && r() < 0.7) continue;
      w.bld[t] = kind; w.bldL[t] = BLD_LIFE; w.bldN++; o.en[i] -= 0.3;
      if (w.bio && w.o.id[i] === w.bio.id) { w.bio.built = (w.bio.built || 0) + 1; bioLine(w, 'built', 'built ' + w.bio.built + (kind === 2 ? ' dam' : kind === 3 ? ' nest' : kind === 4 ? ' spire' : ' mound') + (w.bio.built === 1 ? '' : 's')); }
    }
  }
  WW.buildStep = buildStep;
  function bioHit(w, i, kind) {
    const b = w.bio; if (!b || b.dead || w.o.id[i] !== b.id) return;
    if (kind === 'ate') { b.ate++; bioLine(w, 'ate', 'ate ' + b.ate + (b.ate === 1 ? ' time' : ' times')); }
    else if (kind === 'fled') { if (w.tick - b.lastFlee > 160) { b.fled++; b.lastFlee = w.tick; bioLine(w, 'fled', b.fled === 1 ? 'fled a stalker' : 'fled a stalker ' + b.fled + ' times'); } }
  }
  WW.follow = function (w, id) {
    w.followId = id || 0; w.bio = null; if (!id) return; const o = w.o;
    for (let i = 0; i < o.hw; i++) if (o.alive[i] && o.id[i] === id) {
      const sp = w.species && w.species[o.lin[i]], nm = sp ? sp.name : 'the ancestors';
      w.bio = { id, sp: o.sp[i], lin: o.lin[i], lines: [], refs: {}, ate: 0, fled: 0, young: 0, kids: [], dead: false, cause: '', lastFlee: -999, born: w.tick - o.age[i] };
      w.bio.lines.push({ day: dayOf(w, w.bio.born), txt: o.gen[i] > 0 ? 'born to ' + nm : 'an ancestor, one of the first ' + (o.sp[i] === 0 ? 'grazers' : o.sp[i] === 1 ? 'stalkers' : 'crystal beings') });
      return;
    }
  };
  function bioDeath(w, i, cause) {
    const b = w.bio; if (!b || b.dead || w.o.id[i] !== b.id) return; const o = w.o, tile = clamp(o.y[i] | 0, 0, N - 1) * N + clamp(o.x[i] | 0, 0, N - 1);
    const t = cause === 'age' ? 'died of old age' : cause === 'starve' ? 'starved' : cause === 'heat' ? (w.temp[tile] < o.opt[i] ? 'died of cold' : 'died of heat') : cause === 'fire' ? 'burned in a fire' : cause === 'predation' ? 'was caught by a stalker' : cause === 'plague' ? 'died of the plague' : cause === 'drown' ? 'drowned' : 'died';
    b.dead = true; b.cause = t; b.deadAt = w.tick; bioLine(w, 'death', t);
  }
  function gauss(r) { return (r() + r() + r() - 1.5) * 1.15; }
  function spawn(w, sp, x, y, en, age, parent) {
    const o = w.o; if (w.cnt[sp] >= CAP[sp]) return -1;
    let i = o.free.length ? o.free.pop() : o.hw < MAXO ? o.hw++ : -1; if (i < 0) return -1;
    const r = w.rnd, evo = w.law.evolve, tile = (clamp(y | 0, 0, N - 1)) * N + clamp(x | 0, 0, N - 1);
    o.x[i] = x; o.y[i] = y; o.sp[i] = sp; o.en[i] = en; o.age[i] = age; o.alive[i] = 1; o.id[i] = o.nextId++; o.ang[i] = r() * TAU; o.tm[i] = (r() * 8) | 0; o.cd[i] = 100 + ((r() * 100) | 0); o.mode[i] = 0;
    if (parent !== null) {                                                    // inherit + mutate (Accelerated Evolution: bigger, more frequent changes)
      const m = BASEMUT * (evo ? 1 + 4 * S(w, 'evolve') : w.law.mutate ? 1 + 2.5 * S(w, 'mutate') : 1); o.opt[i] = o.opt[parent] + gauss(r) * 0.45 * m; o.tol[i] = clamp(o.tol[parent] + gauss(r) * 0.25 * m, 5, 40); o.spd[i] = clamp(o.spd[parent] * (1 + gauss(r) * 0.03 * m), 0.6, 1.6); o.gen[i] = o.gen[parent] + 1; o.lin[i] = o.lin[parent]; o.size[i] = clamp(o.size[parent] * (1 + gauss(r) * 0.04 * m), 0.5, 2); o.skin[i] = o.skin[parent]; o.bt[i] = o.bt[parent] ? (r() < 0.08 ? 0 : 1) : (r() < BUILDMUT * (evo ? 3 : 1) ? 1 : 0);
      { const ls = w.species && w.species[o.lin[i]], dr = ls && ls.drift; if (dr) { const k = DRIFT * (evo ? 1 + 3 * S(w, 'evolve') : w.law.mutate ? 1 + 1.5 * S(w, 'mutate') : 1); o.opt[i] += dr[0] * 6 * k; o.tol[i] = clamp(o.tol[i] + dr[1] * 8 * k, 5, 40); o.spd[i] = clamp(o.spd[i] + dr[2] * 0.3 * k, 0.6, 1.6); o.size[i] = clamp(o.size[i] + dr[3] * 0.35 * k, 0.5, 2); } }
      if (w.isl && w.islDrift) { const id = w.isl[(clamp(y | 0, 0, N - 1)) * N + clamp(x | 0, 0, N - 1)], dd = w.islDrift[id]; if (dd) { const k = DRIFT * 0.8 * (evo ? 1 + 3 * S(w, 'evolve') : 1); o.opt[i] += dd[0] * 6 * k; o.tol[i] = clamp(o.tol[i] + dd[1] * 8 * k, 5, 40); o.spd[i] = clamp(o.spd[i] + dd[2] * 0.3 * k, 0.6, 1.6); o.size[i] = clamp(o.size[i] + dd[3] * 0.35 * k, 0.5, 2); } }
      if (evo && Math.abs(o.opt[i] - o.opt[parent]) > 1) w.ev.adapt++;
    } else { o.opt[i] = clamp(w.temp[tile] + 4 + gauss(r) * 2.5, 2, 32); o.tol[i] = 11 + r() * 5; o.spd[i] = 0.85 + r() * 0.3; o.gen[i] = 0; o.size[i] = 1; o.skin[i] = 0; o.bt[i] = r() < 0.025 ? 1 : 0; o.lin[i] = WW.founderLineage(w, sp); }
    o.max[i] = sp === SP.HERB ? 1500 + r() * 700 : sp === SP.PRED ? 2000 + r() * 800 : 700 + r() * 400;
    w.cnt[sp]++; w.ev.births[sp]++;
    if (w.bio && parent !== null && w.o.id[parent] === w.bio.id && !w.bio.dead) { w.bio.young++; w.bio.kids.push(o.id[i]); bioLine(w, 'young', 'had ' + w.bio.young + (w.bio.young === 1 ? ' young' : ' young')); }
    return i;
  }
  WW.spawnOrganism = spawn;
  /* everything died: restart life from the ancestor blobs (the founder lineages are revived and lose their evolved traits) */
  WW.reseed = function (w) {
    const r = w.rnd; let bx = 64, by = 64, bf = -1; for (let k = 0; k < 400; k++) { const x = 8 + (r() * 112 | 0), y = 8 + (r() * 112 | 0), i = y * N + x; if (!w.isWater[i] && w.terrain[i] !== T.ROCK && w.fertility[i] + w.veg[i] > bf) { bf = w.fertility[i] + w.veg[i]; bx = x; by = y; } }
    for (let sp = 0; sp < 2; sp++) { const id = WW.founderLineage(w, sp), s = w.species[id]; s.extinct = false; s.extinctAt = -1; s.found = { opt: 0, tol: 0, spd: 1, size: 1, set: false }; s.born = w.tick; s.count = 0; s.env = Object.keys(w.law).filter(k => w.law[k]); }
    for (let k = 0; k < 60 && w.cnt[0] < 28; k++) { const x = bx + (r() - 0.5) * 12, y = by + (r() - 0.5) * 12; if (x < 2 || y < 2 || x > 125 || y > 125 || w.isWater[(y | 0) * N + (x | 0)]) continue; spawn(w, 0, x, y, 6, 0, null); }
    for (let k = 0; k < 40 && w.cnt[1] < 6; k++) { const x = bx + (r() - 0.5) * 14, y = by + (r() - 0.5) * 14; if (x < 2 || y < 2 || x > 125 || y > 125 || w.isWater[(y | 0) * N + (x | 0)]) continue; spawn(w, 1, x, y, 7, 0, null); }
    w.tempBias = 0; w.tempBiasEnd = 0; for (let i = 0; i < NN; i++) w.fire[i] = 0; return [bx, by];
  };
  /* era disasters: pure functions on the world, run inside the Worker (or the page in local mode) */
  /* a law flip also changes the world at once (the slow rules then carry on): snow front, fires, crystal clusters, creeping flood, rain */
  WW.lawKick = function (w, a) {
    const pts = a.pts || [], id = a.law, r = w.rnd;
    if (id === 'frozen') { for (let i = 0; i < NN; i++) if (!w.isWater[i] && w.terrain[i] !== T.ROCK) w.snow[i] = Math.max(w.snow[i], 0.55); }
    else if (id === 'spont') { for (const p of pts) { const i = p[1] * N + p[0]; if (!w.isWater[i]) { w.fire[i] = 0.9; w.ev.ignitions++; } } }
    else if (id === 'crystal' || id === 'bloom') { for (const p of pts) for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) { const i = (p[1] + dy) * N + p[0] + dx; if (i >= 0 && i < NN && !w.isWater[i] && w.terrain[i] !== T.ROCK) w.crystal[i] = Math.min(14, w.crystal[i] + (dx || dy ? 2.2 : 4.5)); } }
    else if (id === 'seas') { w.flv = Math.max(w.flv, 3.2); }
    else if (id === 'blood') { w.rain = Math.max(w.rain, 0.7); w.rainTarget = 0.8; w.stormLeft = Math.max(w.stormLeft, 500); }
    else if (id === 'birth') { for (let k = 0; k < 40; k++) { const i = (r() * NN) | 0; if (!w.isWater[i]) w.veg[i] = Math.min(1, w.veg[i] + 0.3); } }
  };
  WW.disaster = function (w, type, arg) {
    if (type === 'kick') return WW.lawKick(w, arg || {});
    const r = w.rnd, o = w.o, sev = arg && arg.sev !== undefined ? arg.sev : 1, RB = 3 + 6 * sev;
    if (type === 'comet') {
      let cx = 0, cy = 0; for (let k = 0; k < 200; k++) { cx = 12 + r() * 104; cy = 12 + r() * 104; if (!w.isWater[(cy | 0) * N + (cx | 0)] && w.terrain[(cy | 0) * N + (cx | 0)] !== T.ROCK) break; }
      if (arg && arg.x !== undefined) { cx = arg.x; cy = arg.y; }
      for (let y = Math.max(0, cy - RB | 0); y <= Math.min(N - 1, cy + RB | 0); y++) for (let x = Math.max(0, cx - RB | 0); x <= Math.min(N - 1, cx + RB | 0); x++) { const d = Math.hypot(x - cx, y - cy), i = y * N + x; if (d > RB || w.isWater[i]) continue; if (d < RB * 0.66 && r() < 0.8) { w.fire[i] = 0.9; w.ev.ignitions++; } if (d < 2.5) { w.crystal[i] = Math.min(14, w.crystal[i] + 5); w.tree[i] = 0; w.treeDirty = true; } }
      for (let i = 0; i < o.hw; i++) if (o.alive[i] && Math.hypot(o.x[i] - cx, o.y[i] - cy) < RB - 0.5) kill(w, i, 'fire');
      w.impact = { x: cx, y: cy, tick: w.tick }; return;
    }
    if (type === 'iceage') { w.tempBias = -15 * sev; w.tempBiasEnd = w.tick + 1800; return; }
    if (type === 'plague') { for (let i = 0; i < o.hw; i++) if (o.alive[i] && o.sp[i] === SP.HERB && r() < 0.5 * sev) kill(w, i, 'plague'); return; }
  };
  function kill(w, i, cause) {
    const o = w.o; if (!o.alive[i]) return; if (w.bio && w.bio.id === o.id[i]) bioDeath(w, i, cause); o.alive[i] = 0; o.free.push(i); w.cnt[o.sp[i]]--; w.deaths[cause]++;
    const tile = clamp(o.y[i] | 0, 0, N - 1) * N + clamp(o.x[i] | 0, 0, N - 1);
    w.fertility[tile] = Math.min(1, w.fertility[tile] + 0.03);
    w.bones[tile] = Math.min(1, w.bones[tile] + 0.7);                         // carcass, then bones, where creatures die
    if (w.law.crystal) w.crystal[tile] = Math.min(14, w.crystal[tile] + (o.sp[i] === SP.CRYS ? 3.6 : o.sp[i] === SP.PRED ? 2.2 : 1.5));   // CRYSTAL DEATH
  }

  function passable(w, sp, tx, ty) {
    if (tx < 0 || ty < 0 || tx >= N || ty >= N) return false; const i = ty * N + tx, t = w.terrain[i]; if (w.flood[i] > 0.5 && sp !== SP.CRYS) return false;
    if (t === T.DEEP) return w.temp[i] < -3;                                   // frozen sea can be walked on
    if (t === T.ROCK) return sp === SP.CRYS;
    return true;
  }

  /* ---------------------------------------------------------------- one simulation tick */
  WW.step = function (w) {
    const law = w.law, r = w.rnd, tk = ++w.tick, o = w.o, T0 = w.temp;
    // sun & weather
    w.sun = daylight(w);
    if (--w.rainTimer <= 0) { if (w.stormLeft > 0) { w.stormLeft = 0; w.rainTarget = 0; w.rainTimer = (law.blood ? 180 : 360) + (r() * 300 | 0); } else { w.stormLeft = 160 + (r() * 160 | 0); w.rainTarget = 0.5 + r() * 0.5; w.rainTimer = w.stormLeft; } }
    w.rain += (w.rainTarget - w.rain) * 0.02;
    // Fever Forest needs tree counts (3x3) - refresh lazily
    if (w.treeDirty || (tk & 7) === 0) { const tr = w.tree, tc = w.treeCnt; for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) { let c = 0; for (let dy = -1; dy <= 1; dy++) { const yy = y + dy; if (yy < 0 || yy >= N) continue; for (let dx = -1; dx <= 1; dx++) { const xx = x + dx; if (xx >= 0 && xx < N) c += tr[yy * N + xx]; } } tc[y * N + x] = c; } w.treeDirty = false; }
    // temperature: relax toward (climate + sun term + tree heat + fire heat), then diffuse
    const sunMag = (law.frozen ? -16 * S(w, 'frozen') : 12) * w.sun, fev = law.fever ? 2.2 * S(w, 'fever') : 0, tb = w.tempBias, base = w.base, fire = w.fire, tc = w.treeCnt, wat = w.isWater;
    for (let i = 0; i < NN; i++) {
      const wt = wat[i], tgt = base[i] + sunMag * (wt ? (law.frozen ? 0.95 : 0.4) : 1) + fev * tc[i] + fire[i] * 30 + (wt ? 0 : tb);
      T0[i] += (tgt - T0[i]) * (wt ? 0.03 : 0.08);
    }
    for (let y = 1; y < N - 1; y++) for (let x = 1; x < N - 1; x++) { const i = y * N + x; if (wat[i]) continue; T0[i] += 0.12 * ((T0[i - 1] + T0[i + 1] + T0[i - N] + T0[i + N]) * 0.25 - T0[i]); }
    // fire (every tick; only burning tiles do work)
    let nf = 0, rn = w.rain;
    for (let i = 0; i < NN; i++) {
      const f = fire[i]; if (f <= 0) continue; nf++;
      const x = i % N, y = (i / N) | 0, hasTree = w.tree[i];
      const fuel = w.veg[i] + (hasTree ? 0.8 : 0);
      w.veg[i] = Math.max(0, w.veg[i] - 0.022);
      if (hasTree && r() < 0.035) { w.tree[i] = 0; w.charTree[i] = 1; w.treeDirty = true; }
      const nb = [i - 1, i + 1, i - N, i + N];
      for (let k = 0; k < 4; k++) {
        const j = nb[k]; if (j < 0 || j >= NN || (k < 2 && (j / N | 0) !== y) || fire[j] > 0 || wat[j]) continue;
        const fj = w.veg[j] + (w.tree[j] ? 0.8 : 0); if (fj < 0.12 || w.burnt[j] > 0.4) continue;
        if (r() < 0.07 * (w.fireK || 1) * f * (0.35 + fj) * (1 - 0.85 * w.moisture[j])) { fire[j] = 0.55; w.ev.ignitions++; }
      }
      let nfv = f - 0.0085 - (fuel < 0.12 ? 0.05 : 0) - rn * 0.012; 
      if (nfv <= 0.02) {                                                      // fire subsides
        fire[i] = 0; w.burnt[i] = 1; w.burnCount[i] = Math.min(255, w.burnCount[i] + 1); w.fertility[i] = Math.min(1, w.fertility[i] + 0.25);
        if (law.birth) {                                                       // BURNING BIRTH
          w.veg[i] = 0.55 + r() * 0.4; if ((w.charTree[i] && r() < 0.85) || r() < 0.08) { w.tree[i] = 1; w.treeDirty = true; } w.charTree[i] = 0; w.burnt[i] = 0.7; w.ev.regrow++;
        } else { w.charTree[i] = 0; }
      } else fire[i] = nfv;
    }
    w.ev.fireTiles = nf;
    // staggered tile pass: vegetation, moisture, snow, ignition, crystal genesis (each tile every 4 ticks)
    const dt = 4, light = law.inverse ? (1 - w.sun) : w.sun, blood = law.blood && rn > 0.15;
    for (let i = tk & 3; i < NN; i += 4) {
      const t = w.terrain[i], x = i % N, y = (i / N) | 0, T1 = T0[i];
      // moisture
      if (!wat[i]) {
        let m = w.moisture[i]; m += dt * 0.02 * (w.moisture0[i] - m) + rn * 0.045 * dt; if (T1 > 35) m -= 0.0025 * dt * (T1 - 35) / 8; w.moisture[i] = clamp(m, 0, 1);
        // snow
        if (T1 < 0.5) w.snow[i] = Math.min(1, w.snow[i] + 0.004 * dt * (1 + rn * 3)); else if (T1 > 2) w.snow[i] = Math.max(0, w.snow[i] - 0.03 * dt);
        if (w.burnt[i] > 0) w.burnt[i] = Math.max(0, w.burnt[i] - 0.0016 * dt - rn * 0.0008 * dt);
      }
      if (t === T.GRASS || t === T.SAND || t === T.ROCK) {
        let v = w.veg[i];
        const tf = Math.exp(-(((T1 - 20) / 15) ** 2)), mf = clamp(w.moisture[i] * 1.6, 0, 1), ff = 0.3 + 0.7 * w.fertility[i] + w.mineral[i] * 0.05;
        const nvx = (x > 0 ? w.veg[i - 1] : 0) + (x < N - 1 ? w.veg[i + 1] : 0) + (y > 0 ? w.veg[i - N] : 0) + (y < N - 1 ? w.veg[i + N] : 0);
        const growth = light * tf * mf * ff * (t === T.GRASS ? 1 : t === T.SAND ? 0.25 : 0.1);
        const seedBoost = Math.max(v, 0.03 + nvx * 0.04);
        v += dt * 0.012 * growth * seedBoost * (1 - v) * 4;
        if (blood) { v += dt * 0.004 * rn * (1 - v); w.fertility[i] = Math.min(1, w.fertility[i] + dt * 0.0006 * rn); }       // BLOOD RAIN
        let decay = 0.0005; if (T1 > 48 || T1 < -12) decay += 0.02; if (law.night) decay += 0.0018; if (w.crystal[i] > 6) decay += 0.003;
        v -= dt * decay * (v > 0.02 ? 1 : 0); w.veg[i] = clamp(v, 0, 1);
        // forest succession / dieback
        if (t === T.GRASS) {
          if (!w.tree[i]) { if (v > 0.8 && w.fertility[i] > 0.35 && w.moisture[i] > 0.28 && w.burnt[i] < 0.3) { const tn = (x > 0 ? w.tree[i - 1] : 0) + (x < N - 1 ? w.tree[i + 1] : 0) + (y > 0 ? w.tree[i - N] : 0) + (y < N - 1 ? w.tree[i + N] : 0); if (tn && r() < 0.0035 * dt * tn) { w.tree[i] = 1; w.treeDirty = true; } } }
          else if (v < 0.12 && r() < 0.05) { w.tree[i] = 0; w.treeDirty = true; }
        }
        // SPONTANEOUS COMBUSTION
        if (law.spont && fire[i] === 0 && T1 > IGN && (v > 0.15 || w.tree[i]) && w.burnt[i] < 0.35 && r() < 0.35) { fire[i] = 0.7; w.ev.ignitions++; if (w.burnCount[i] > 0) w.ev.reignite++; }
        // LIVING STONE
        if (law.stone && w.crystal[i] >= 3 && w.cnt[SP.CRYS] < CAP[2] && r() < 0.22) { w.crystal[i] -= 3; if (spawn(w, SP.CRYS, x + 0.5, y + 0.5, 6, 0, null) >= 0) w.ev.genesis++; }
      } else if (law.stone && w.crystal[i] >= 3 && w.cnt[SP.CRYS] < CAP[2] && r() < 0.22) { w.crystal[i] -= 3; if (spawn(w, SP.CRYS, x + 0.5, y + 0.5, 6, 0, null) >= 0) w.ev.genesis++; }
    }
    // spatial hash
    const gh = w.gHead, gn = w.gNext; gh.fill(-1);
    for (let i = 0; i < o.hw; i++) if (o.alive[i]) { const c = ((o.y[i] >> 3) << 4) + (o.x[i] >> 3); gn[i] = gh[c]; gh[c] = i; }
    agents(w);
    if (tk % 400 === 0 && w.cnt[1] === 0 && w.cnt[0] > 250) { for (let k = 0; k < 3; k++) { const x = 4 + r() * 120, y = 4 + r() * 120, t = w.terrain[(y | 0) * N + (x | 0)]; if (t === T.GRASS) spawn(w, SP.PRED, x, y, 8, 300, null); } }
    // bookkeeping
    if ((tk % 10) === 0) record(w);
    if (w.tempBias !== 0 && tk > w.tempBiasEnd) { w.tempBias *= 0.995; if (Math.abs(w.tempBias) < 0.2) w.tempBias = 0; }
    if ((tk % 20) === 0) {
      if (!w.wdist) { const wd = w.wdist = new Uint8Array(NN).fill(255), q = []; for (let i = 0; i < NN; i++) if (w.isWater[i]) { wd[i] = 0; q.push(i); } for (let h = 0; h < q.length; h++) { const i = q[h], x = i % N, y = (i / N) | 0; for (const j of [x > 0 ? i - 1 : -1, x < N - 1 ? i + 1 : -1, y > 0 ? i - N : -1, y < N - 1 ? i + N : -1]) if (j >= 0 && wd[j] === 255) { wd[j] = wd[i] + 1; q.push(j); } } }
      const tl = law.seas ? Math.min(7, 3.5 * S(w, 'seas')) : 0; w.flv += Math.max(-0.12, Math.min(0.06, tl - w.flv));
      if (w.flv > 0.01 || w.flvOn) { w.flvOn = w.flv > 0.01; for (let i = 0; i < NN; i++) { const d = w.wdist[i], f = d > 0 && d !== 255 ? Math.max(0, Math.min(1, w.flv - d + 1)) : 0; if (f > 0.5 && w.flood[i] <= 0.5 && w.veg[i] > 0) w.veg[i] *= 0.7; w.flood[i] = f; } const o2 = w.o; for (let i = 0; i < o2.hw; i++) if (o2.alive[i] && o2.sp[i] !== SP.CRYS && w.flood[(o2.y[i] | 0) * N + (o2.x[i] | 0)] > 0.5 && w.rnd() < 0.08) kill(w, i, 'drown'); }
      if (w.cnt[1] < 3 && w.cnt[0] > 60 && w.rnd() < 0.3 && !WW.LAWS.some(l => law[l.id] && l.id !== 'night')) {   // with no laws bending the world, a stray hunter wanders in from beyond the map: the baseline ecosystem never loses its stalkers
        for (let k = 0; k < 30; k++) { const x = 3 + w.rnd() * 122, y = 3 + w.rnd() * 122; if (!w.isWater[(y | 0) * N + (x | 0)] && w.terrain[(y | 0) * N + (x | 0)] !== T.ROCK) { spawn(w, SP.PRED, x, y, 9, 0, null); break; } } }
      if (law.plague) { const o2 = w.o, p = 0.012 * S(w, 'plague'); for (let i = 0; i < o2.hw; i++) if (o2.alive[i] && o2.sp[i] === SP.PRED && w.rnd() < p) kill(w, i, 'plague'); }
      if (law.bloom) { const n = 5 * S(w, 'bloom'); for (let k = 0; k < n; k++) { const t = (w.rnd() * NN) | 0; if (!w.isWater[t] && w.mineral[t] > 0.45) w.crystal[t] = Math.min(14, w.crystal[t] + 0.9); } }
    }
    if ((tk % 20) === 0) { const b = w.bones; for (let i = 0; i < NN; i++) if (b[i] > 0) { b[i] *= 0.6; if (b[i] < 0.1) b[i] = 0; } }
    if ((tk % 100) === 37) buildStep(w);
    if ((tk % 40) === 0) { const ev = WW.speciesUpdate(w); if (ev.length) (w.speciesEvents = w.speciesEvents || []).push(...ev); }
  };

  function nearby(w, x, y, rad, cb) {          // visit organisms in cells around (x,y); cb returns true to stop
    const gh = w.gHead, gn = w.gNext, c0 = Math.max(0, (x - rad) >> 3), c1 = Math.min(15, (x + rad) >> 3), r0 = Math.max(0, (y - rad) >> 3), r1 = Math.min(15, (y + rad) >> 3);
    for (let cy = r0; cy <= r1; cy++) for (let cx = c0; cx <= c1; cx++) for (let j = gh[cy * 16 + cx]; j >= 0; j = gn[j]) if (cb(j)) return;
  }

  function agents(w) {
    const o = w.o, r = w.rnd, law = w.law, hunger = law.hunger ? 1 + S(w, 'hunger') : 1, lg = law.lowgrav ? 1.15 : 1, immortal = law.immortal, evo = law.evolve, T0 = w.temp, hw = o.hw;
    for (let i = 0; i < hw; i++) {
      if (!o.alive[i]) continue;
      const sp = o.sp[i], tx = clamp(o.x[i] | 0, 0, N - 1), ty = clamp(o.y[i] | 0, 0, N - 1), tile = ty * N + tx, Tt = T0[tile];
      o.age[i]++; o.cd[i]--;
      if (o.gen[i] > 0 && o.age[i] < EGG_T && sp !== SP.CRYS) continue;       // an egg: it sits in its nest until it hatches
      o.en[i] -= (sp === SP.HERB ? (o.mode[i] === 4 ? 0.007 : 0.016) : sp === SP.PRED ? PBR[5] * (w.cnt[1] <= 10 ? 0.5 + 0.05 * w.cnt[1] : 1) : 0.009) * hunger * (0.8 + 0.2 * o.spd[i]) * (0.7 + 0.3 * o.size[i]);
      // thermal stress + adaptation
      const dev = Math.abs(Tt - o.opt[i]) - o.tol[i];
      if (dev > 0) { o.en[i] -= dev * 0.004; if (r() < dev * 0.0007) { kill(w, i, 'heat'); continue; } }
      const ar = evo ? 0.004 : 0.00035; o.opt[i] += (Tt - o.opt[i]) * ar; if (evo && dev > 0) o.tol[i] = Math.min(40, o.tol[i] + 0.004);
      if (w.fire[tile] > 0.2 && r() < 0.3) { kill(w, i, 'fire'); continue; }
      if (!immortal && o.age[i] > o.max[i]) { kill(w, i, 'age'); continue; }
      if (o.en[i] <= 0) { kill(w, i, 'starve'); continue; }
      let speed = 0;
      if (sp === SP.HERB) {
        if (--o.tm[i] <= 0) {
          let fx = 0, fy = 0, n = 0; const px = o.x[i], py = o.y[i];
          nearby(w, px, py, 7, j => { if (o.sp[j] === SP.PRED && o.alive[j]) { const dx = px - o.x[j], dy = py - o.y[j], d2 = dx * dx + dy * dy; if (d2 < 49) { fx += dx / (d2 + 0.5); fy += dy / (d2 + 0.5); n++; } } return false; });
          if (n) { o.ang[i] = Math.atan2(fy, fx); o.mode[i] = 2; o.tm[i] = 3; if (w.bio) bioHit(w, i, 'fled'); }
          else if (!law.night && w.sun < 0.22 && o.en[i] > 5 && ((o.id[i] * 2654435761) >>> 0) % 100 < 70) { o.mode[i] = 4; o.tm[i] = 12; }   // night: most grazers curl up and sleep
          else if (o.en[i] < 6.5) {
            if (w.veg[tile] > 0.3) { o.mode[i] = 1; o.tm[i] = 6; }
            else { let best = -1, bs = -1; for (let k = 0; k < 10; k++) { const a = r() * TAU, d = 1.5 + r() * 4, bx = (px + Math.cos(a) * d) | 0, by = (py + Math.sin(a) * d) | 0; if (!passable(w, sp, bx, by)) continue; const b = by * N + bx; if (w.fire[b] > 0) continue; const s = w.veg[b] - d * 0.02 + (w.isWater[b] ? -1 : 0); if (s > bs) { bs = s; best = a; } } if (best >= 0) o.ang[i] = best; o.mode[i] = 0; o.tm[i] = 8 + (r() * 8 | 0); }
          } else {
            const wd = w.wdist ? w.wdist[tile] : 255;
            if (wd === 1 && r() < 0.28) { let bx = 0, by = 0; for (let k = 0; k < 8; k++) { const a2 = k * TAU / 8, qx = clamp((px + Math.cos(a2) * 1.2) | 0, 0, N - 1), qy = clamp((py + Math.sin(a2) * 1.2) | 0, 0, N - 1); if (w.isWater[qy * N + qx]) { bx = Math.cos(a2); by = Math.sin(a2); break; } } o.ang[i] = Math.atan2(by, bx); o.mode[i] = 3; o.tm[i] = 40 + (r() * 30 | 0); }   // drink at the water's edge
            else if (wd > 1 && wd <= 7 && r() < 0.09) { let bd2 = wd, ba = -1; for (let k = 0; k < 8; k++) { const a2 = k * TAU / 8, qx = clamp((px + Math.cos(a2) * 1.6) | 0, 0, N - 1), qy = clamp((py + Math.sin(a2) * 1.6) | 0, 0, N - 1), d2 = w.wdist[qy * N + qx]; if (d2 < bd2) { bd2 = d2; ba = a2; } } if (ba >= 0) { o.ang[i] = ba; o.mode[i] = 0; o.tm[i] = 14; } else { o.ang[i] += (r() - 0.5) * 1.4; o.mode[i] = 0; o.tm[i] = 10; } }
            else { o.ang[i] += (r() - 0.5) * 1.4; o.mode[i] = r() < 0.3 ? 1 : 0; o.tm[i] = 8 + (r() * 14 | 0); }
          }
        }
        const md = o.mode[i];
        if (o.en[i] < 8.5 && w.veg[tile] > 0.12 && md !== 2 && md !== 4) { const e = Math.min(w.veg[tile], 0.1); w.veg[tile] -= e; o.en[i] += e * 2.4; if (w.bio && w.bio.id === o.id[i]) { if (!w.bio.eatT || w.tick - w.bio.eatT > 30) bioHit(w, i, 'ate'); w.bio.eatT = w.tick; } }
        speed = md === 2 ? 0.1 : (md === 1 || md === 3 || md === 4) ? 0.0 : 0.045; speed *= o.spd[i] * lg * (law.hunger && o.en[i] < 6.5 ? 1.6 : 1);
        if (o.cd[i] <= 0 && o.en[i] > 7.2 && o.age[i] > 120) { let crowd = 0; const qx = o.x[i], qy = o.y[i]; nearby(w, qx, qy, 3, j => { if (o.sp[j] === SP.HERB && o.alive[j] && j !== i) { const dx = o.x[j] - qx, dy = o.y[j] - qy; if (dx * dx + dy * dy < 9) crowd++; } return crowd >= 5; }); if (crowd >= 5) { o.cd[i] = 40; } else if (spawn(w, SP.HERB, o.x[i], o.y[i], 3, 0, i) >= 0) { o.en[i] -= 3.4; o.cd[i] = 380; } else o.cd[i] = 60; }
      } else if (sp === SP.PRED) {
        if (--o.tm[i] <= 0) {
          let tgt = -1, bd = PBR[4] * PBR[4]; const px = o.x[i], py = o.y[i];
          if (o.en[i] < PBR[3]) nearby(w, px, py, PBR[4], j => { if (o.sp[j] === SP.HERB && o.alive[j]) { const dx = o.x[j] - px, dy = o.y[j] - py, d2 = dx * dx + dy * dy; if (d2 < bd) { bd = d2; tgt = j; } } return false; });
          if (tgt >= 0) { o.ang[i] = Math.atan2(o.y[tgt] - py, o.x[tgt] - px); o.mode[i] = 2; o.tm[i] = 3; o.mem = tgt; }
          else {                                                                  // no prey in sight: follow the scent of the herd (centroid of grazers within 18 tiles) when hungry
            let cx = 0, cy = 0, cn = 0; if (o.en[i] < PBR[3] + 1) nearby(w, px, py, 18, j => { if (o.sp[j] === SP.HERB && o.alive[j]) { cx += o.x[j]; cy += o.y[j]; cn++; } return false; });
            if (cn >= 3) o.ang[i] = Math.atan2(cy / cn - py, cx / cn - px) + (r() - 0.5) * 0.6; else o.ang[i] += (r() - 0.5) * 1.2;
            o.mode[i] = 0; o.tm[i] = 10 + (r() * 14 | 0); }
        }
        if (o.mode[i] === 2) {
          const px = o.x[i], py = o.y[i]; nearby(w, px, py, 1, j => { if (o.sp[j] === SP.HERB && o.alive[j]) { const dx = o.x[j] - px, dy = o.y[j] - py; if (dx * dx + dy * dy < 0.8 && r() < (w.cnt[1] <= 10 ? 0.5 : 0.35) * Math.min(1, w.cnt[0] / 80)) { kill(w, j, 'predation'); if (w.bio && w.bio.id === o.id[i]) bioHit(w, i, 'ate'); o.en[i] = Math.min(13, o.en[i] + PBR[6]); o.mode[i] = 0; o.tm[i] = 12; return true; } } return false; });
        }
        speed = (o.mode[i] === 2 ? 0.068 : 0.04) * o.spd[i] * lg;
        if (o.cd[i] <= 0 && o.en[i] > 8.5 && o.age[i] > 250) { if (w.cnt[1] >= 1.05 * (6 + 0.11 * w.cnt[0])) o.cd[i] = 80; else if (spawn(w, SP.PRED, o.x[i], o.y[i], 4, 0, i) >= 0) { o.en[i] -= 4; const pf = w.cnt[0] / CAP[0]; o.cd[i] = PBR[0] + PBR[1] * (1 - Math.min(1, pf)) * (1 - Math.min(1, pf)) + Math.max(0, w.cnt[1] / (6 + 0.11 * w.cnt[0]) - 0.75) * 2400 - (w.cnt[1] <= 4 ? 150 : 0); if (o.cd[i] < 60) o.cd[i] = 60; } else o.cd[i] = 100; }
      } else {                                                                 // crystalline organism
        if (--o.tm[i] <= 0) {
          const px = o.x[i], py = o.y[i]; let best = -1, bs = 0.05;
          for (let k = 0; k < 8; k++) { const a = r() * TAU, d = 1 + r() * 5, bx = (px + Math.cos(a) * d) | 0, by = (py + Math.sin(a) * d) | 0; if (!passable(w, sp, bx, by)) continue; const c = w.crystal[by * N + bx]; if (c > bs) { bs = c; best = a; } }
          if (best >= 0) o.ang[i] = best; else o.ang[i] += (r() - 0.5) * 1.5; o.tm[i] = 10 + (r() * 12 | 0);
        }
        if (w.crystal[tile] > 0.05 && o.en[i] < 9) { w.crystal[tile] -= 0.02; o.en[i] += 0.22; }
        else if (w.mineral[tile] > 0.5 && o.en[i] < 9 && r() < 0.2) o.en[i] += 0.04;
        speed = 0.028 * o.spd[i] * lg;
      }
      if (speed > 0) {
        if (w.isWater[tile]) speed *= 0.55;
        const nx = o.x[i] + Math.cos(o.ang[i]) * speed, ny = o.y[i] + Math.sin(o.ang[i]) * speed;
        if (passable(w, sp, nx | 0, ny | 0) && w.fire[(ny | 0) * N + (nx | 0)] <= 0.1) { o.x[i] = nx; o.y[i] = ny; } else { o.ang[i] += 1.2 + r() * 1.8; o.tm[i] = 0; }
      }
    }
  }

  function record(w) {
    const h = w.hist, k = w.histN % HIST;
    h.herb[k] = w.cnt[0]; h.pred[k] = w.cnt[1]; h.crys[k] = w.cnt[2]; h.veg[k] = avgVeg(w) * 100; h.fire[k] = w.ev.fireTiles;
    let cs = 0; for (let i = 0; i < NN; i += 3) cs += w.crystal[i]; h.crystal[k] = cs * 3; w.histN++;
  }
  WW.HIST = HIST; WW.SERIES = SERIES; WW.CAP = CAP; WW.DAY = DAY; WW.IGN = IGN; WW.totalOrgs = w => w.cnt[0] + w.cnt[1] + w.cnt[2];
  WW.crystalTotal = w => { let s = 0; for (let i = 0; i < NN; i++) s += w.crystal[i]; return s; };
})(globalThis);
