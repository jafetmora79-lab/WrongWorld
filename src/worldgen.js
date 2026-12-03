/* worldgen.js - procedural 128x128 world from a seed. Produces typed arrays only; the renderer decides which art goes where. */
(function (G) {
  const WW = G.WW = G.WW || {}, N = 128, NN = N * N, T = { DEEP: 0, SHALLOW: 1, SAND: 2, GRASS: 3, ROCK: 4, RIVER: 5 };
  WW.N = N; WW.NN = NN; WW.T = T;
  const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
  WW.WORLD_TYPES = { temperate: 'Temperate', archipelago: 'Archipelago', highlands: 'Highlands', frostland: 'Frostland', badlands: 'Badlands' };
  WW.parseSeed = s => { const p = String(s).split('|'); return { name: p[0], type: WW.WORLD_TYPES[p[1]] ? p[1] : 'temperate' }; };
  WW.generate = function (seedStr) {
    const WT = WW.parseSeed(seedStr).type; seedStr = WW.parseSeed(seedStr).name;
    const seed = WW.hashSeed(seedStr), R = WW.mulberry(seed), nz = WW.makeNoise(R), nz2 = WW.makeNoise(R), nz3 = WW.makeNoise(R), nz4 = WW.makeNoise(R);
    const h = new Float32Array(NN), terrain = new Uint8Array(NN);
    const isl = []; if (WT === 'archipelago') { for (let k = 0; k < 80 && isl.length < 8; k++) { const ang = R() * 6.283, rad = 8 + R() * 44, c = { x: 64 + Math.cos(ang) * rad, y: 64 + Math.sin(ang) * rad, r: 11 + R() * 14 }; if (isl.every(o => Math.hypot(o.x - c.x, o.y - c.y) > (o.r + c.r) * 0.95)) isl.push(c); } }
    for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
      const d = Math.hypot(x - 64, y - 64) / 64;
      h[y * N + x] = WT === 'archipelago' ? (() => { let b = 0; for (const c of isl) b = Math.max(b, 1 - Math.hypot(x - c.x, y - c.y) / c.r); return b * 1.1 + nz.fbm(x / 9, y / 9, 3) * 0.35 + nz2.fbm(x / 5, y / 5, 2) * 0.12 - 0.4; })() : nz.fbm(x / 26, y / 26, 5) * 0.8 + nz2.fbm(x / 8, y / 8, 2) * 0.2 - 0.5 * d * d;
    }
    const sorted = Float32Array.from(h).sort(), q = p => sorted[Math.floor(p * (NN - 1))];
    const arch = WT === 'archipelago', hl = WT === 'highlands', deepL = q(arch ? 0.54 : 0.30), shalL = q(arch ? 0.64 : 0.375), sandL = q(arch ? 0.70 : 0.41), mountL = q(hl ? 0.82 : arch ? 0.985 : 0.90);
    for (let i = 0; i < NN; i++) { const v = h[i]; terrain[i] = v < deepL ? T.DEEP : v < shalL ? T.SHALLOW : v < sandL ? T.SAND : v > mountL ? T.ROCK : T.GRASS; }
    for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) if (Math.min(x, y, N - 1 - x, N - 1 - y) < 2) terrain[y * N + x] = T.DEEP;
    // rivers: steepest descent from high ground to the sea, 4-connected
    const flow = new Uint8Array(NN).fill(255), isW = t => t === T.DEEP || t === T.SHALLOW;
    const peaks = []; for (let i = 0; i < NN; i++) if (terrain[i] === T.ROCK) peaks.push(i); peaks.sort((a, b) => h[b] - h[a]);
    const srcs = []; for (const p of peaks) { if (srcs.length >= 7) break; const px = p % N, py = (p / N) | 0; if (srcs.every(s => Math.hypot(s % N - px, ((s / N) | 0) - py) > 22)) srcs.push(p); }
    const DX = [1, 0, -1, 0], DY = [0, 1, 0, -1];
    for (const s of srcs) {
      let x = s % N, y = (s / N) | 0; const seen = new Set();
      for (let st = 0; st < 600; st++) {
        const i = y * N + x; if (isW(terrain[i])) break; seen.add(i);
        let bd = -1, bh = 1e9; for (let d = 0; d < 4; d++) { const nx = x + DX[d], ny = y + DY[d]; if (nx < 0 || ny < 0 || nx >= N || ny >= N) continue; const j = ny * N + nx; if (seen.has(j)) continue; const hv = h[j] + (R() - 0.5) * 0.004; if (hv < bh) { bh = hv; bd = d; } }
        if (bd < 0) break; terrain[i] = T.RIVER; flow[i] = bd; if (h[i] < bh) h[i] = bh + 0.0005;   // fill pits so the river keeps going
        x += DX[bd]; y += DY[bd];
      }
    }
    // distance to water (BFS) -> wetness
    const dist = new Float32Array(NN).fill(999), qu = new Int32Array(NN); let qh = 0, qt = 0;
    for (let i = 0; i < NN; i++) if (isW(terrain[i]) || terrain[i] === T.RIVER) { dist[i] = 0; qu[qt++] = i; }
    while (qh < qt) { const i = qu[qh++], x = i % N, y = (i / N) | 0; for (let d = 0; d < 4; d++) { const nx = x + DX[d], ny = y + DY[d]; if (nx < 0 || ny < 0 || nx >= N || ny >= N) continue; const j = ny * N + nx; if (dist[j] > dist[i] + 1) { dist[j] = dist[i] + 1; qu[qt++] = j; } } }
    const base = new Float32Array(NN), moisture0 = new Float32Array(NN), fertility = new Float32Array(NN), mineral = new Float32Array(NN),
      veg = new Float32Array(NN), tree = new Uint8Array(NN), decor = new Uint8Array(NN), varA = new Uint8Array(NN);
    for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
      const i = y * N + x, t = terrain[i], hn = clamp((h[i] - sandL) / (mountL - sandL + 0.25), 0, 1.2), wet = Math.exp(-dist[i] / 9);
      varA[i] = (R() * 256) | 0;
      if (isW(t) || t === T.RIVER) { base[i] = 9; moisture0[i] = 1; continue; }
      base[i] = 12 - hn * (hl ? 36 : 22) + (nz3.fbm(x / 18, y / 18, 2) - 0.5) * 3;
      moisture0[i] = clamp(0.22 + 0.7 * wet + (nz3.fbm(x / 14 + 9, y / 14, 3) - 0.5) * 0.35, 0.05, 1);
      fertility[i] = clamp(nz4.fbm(x / 12, y / 12, 3) * 0.55 + wet * 0.45 + 0.08 - hn * 0.35, 0, 1);
      mineral[i] = clamp(nz2.fbm(x / 7 + 3, y / 7, 3) * 0.45 + hn * 0.7, 0, 1);
      if (t === T.GRASS || t === T.SAND) {
        const f = nz4.fbm(x / 10 + 40, y / 10, 3), g = fertility[i] * (t === T.GRASS ? 1 : 0.15) * (0.4 + moisture0[i] * 0.8);
        veg[i] = clamp(g * 1.25 + 0.05, 0, 1);
        if (t === T.GRASS && f > 0.5 && fertility[i] > 0.28 && R() < 0.9) { tree[i] = 1; veg[i] = Math.max(veg[i], 0.8); }
        if (t === T.GRASS && !tree[i]) { const r = R(); decor[i] = r < 0.07 ? 1 : r < 0.12 ? 2 : r < 0.16 ? 3 : r < 0.22 ? 4 : r < 0.27 ? 5 : 0; }
      } else if (t === T.ROCK) veg[i] = clamp(fertility[i] * 0.2, 0, 0.2);
    }
    return { seed: String(seedStr), h, terrain, flow, base, moisture0, fertility, mineral, veg, tree, decor, varA, levels: { deepL, shalL, sandL, mountL } };
  };
})(globalThis);
