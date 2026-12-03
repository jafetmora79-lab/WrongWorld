/* fx.js - "law flips feel spectacular": every law shows a clear world change within 2 s of switching on (particles, screen effects, terrain repaint);
 * a matching sim kick (WW.lawKick) makes the world itself change at once, then the slow rules take over.  Visual only except the kick. */
(function (G) {
  const WW = G.WW = G.WW || {}, N = 128, TS = 16, clamp = (v, a, b) => v < a ? a : v > b ? b : v, rnd = Math.random, pick = a => a[(rnd() * a.length) | 0];
  const DUR = 3, CAP = 700;
  /* per-law look. rise/float/dust/sparks: coloured particles; dark: multiply tint; flash/vig: additive overlays; burst: sparkle bursts at kick points */
  const FX = {
    night: { dark: [0.5, 40, 55, 120], stars: 70, flash: null },
    longnight: { dark: [0.65, 25, 35, 110], stars: 110 },
    frozen: { sweep: 'snow', flakes: 150, tint: [170, 205, 255], flash: [200, 225, 255] },
    fever: { glow: [255, 130, 40], rise: [[255, 190, 70], [255, 110, 30]], rate: 110, trees: true, flash: [255, 150, 60] },
    spont: { sparks: [[255, 240, 140], [255, 130, 40]], rate: 160, flash: [255, 210, 90], burst: [[255, 200, 80], [255, 90, 30]] },
    birth: { glow: [90, 255, 110], rise: [[130, 255, 130], [210, 255, 170]], rate: 220, flash: [150, 255, 150] },
    hunger: { vig: [210, 30, 30], rise: [[220, 50, 40]], rate: 40, flash: [230, 60, 40] },
    immortal: { glow: [255, 215, 90], rise: [[255, 225, 120], [255, 255, 210]], rate: 160, slow: true, flash: [255, 235, 150] },
    evolve: { helix: true, glow: [80, 255, 220], flash: [200, 255, 240] },
    crystal: { burst: [[150, 255, 240], [190, 150, 255], [255, 255, 255]], flash: [150, 240, 255] },
    stone: { shake: true, glow: [150, 140, 130], dust: [[170, 160, 150], [120, 110, 105]], rate: 240, flash: [160, 150, 140] },
    blood: { redrain: true, dark: [0.25, 255, 90, 100], flash: [255, 40, 60] },
    inverse: { invert: true, scan: [210, 150, 255], flash: [190, 120, 255] },
    mutate: { glitch: true, flash: [255, 120, 255] },
    lowgrav: { glow: [150, 190, 255], float: [[235, 245, 255], [180, 210, 255]], rate: 220, flash: [200, 225, 255] },
    seas: { ripple: [120, 190, 255], wash: [60, 140, 255], flash: [90, 160, 255] },
    bloom: { burst: [[190, 150, 255], [255, 150, 230], [255, 255, 255]], flash: [230, 160, 255] },
    plague: { fog: [110, 210, 60], dark: [0.3, 150, 255, 120], flash: [120, 220, 60] }
  };
  const AMB = { fever: { glow: [255, 130, 40], rise: [[255, 190, 70], [255, 110, 30]], rate: 36, trees: true }, hunger: { vig: [210, 30, 30], rise: [[220, 50, 40]], rate: 8 }, immortal: { glow: [255, 215, 90], rise: [[255, 225, 120], [255, 255, 210]], rate: 50, slow: true }, evolve: { helix: true, rise: [[120, 255, 230], [255, 220, 110]], rate: 14 }, stone: { glow: [150, 140, 130], dust: [[170, 160, 150], [120, 110, 105]], rate: 44 }, lowgrav: { glow: [150, 190, 255], float: [[235, 245, 255], [180, 210, 255]], rate: 60 }, birth: { glow: [90, 255, 110], rise: [[130, 255, 130], [210, 255, 170]], rate: 40 }, mutate: { glitch: true, rise: [[255, 120, 255], [120, 255, 255]], rate: 10 }, inverse: { invert: true, rise: [[210, 150, 255]], rate: 8 }, plague: { fog: [110, 210, 60], rate: 0 } };
  const F = WW.fx = { effects: [], parts: [], pts: [] };
  /* start a flip effect at renderer time tm; returns the kick argument for the sim (positions chosen here so the sparkles and the sim agree) */
  F.flip = function (id, on, R, w) {
    const tm = R ? R.time : 0, cfg = FX[id]; if (!cfg) return null;
    F.effects.length = Math.min(F.effects.length, 4); F.effects.push({ id, on, t0: tm, cfg, seed: rnd() * 1000 });
    const pts = [], cx = R ? R.cx / TS : 64, cy = R ? R.cy / TS : 64, nb = on && cfg.burst ? (id === 'bloom' ? 12 : id === 'crystal' ? 8 : 6) : 0;
    for (let k = 0, tries = 0; k < nb && tries < 200; tries++) { const x = clamp(Math.round(cx + (rnd() - 0.5) * 36), 2, N - 3), y = clamp(Math.round(cy + (rnd() - 0.5) * 22), 2, N - 3), i = y * N + x; if (w && (w.isWater[i] || w.terrain[i] === 4)) continue; pts.push([x, y]); k++; }
    F.pts = pts; return on ? { law: id, cx: Math.round(cx), cy: Math.round(cy), pts } : null;
  };
  function spawn(p) { if (F.parts.length < CAP) F.parts.push(p); }
  /* called from Renderer.draw after the world is painted: ox,oy = camera origin in world px, bw,bh = buffer size */
  F.draw = function (P, R, w, ox, oy, bw, bh, tm, dt) {
    const E = F.effects, amb = []; for (const id in AMB) if (w.law[id]) amb.push(AMB[id]);
    if (!E.length && !F.parts.length && !amb.length) return;
    const items = []; for (let k = E.length - 1; k >= 0; k--) { const e = E[k], u = (tm - e.t0) / (e.on ? DUR : 0.5); if (u >= 1 || u < 0) { E.splice(k, 1); continue; } items.push({ e, c: e.cfg, u, off: !e.on }); }
    for (const a of amb) items.push({ e: null, c: a, u: 0.55, amb: true });
    for (const it of items) {
      const c = it.c, u = it.u, fade = 1 - u, env = it.amb ? 0.4 : (u < 0.15 ? u / 0.15 : u < 0.55 ? 1 : (1 - u) / 0.45);
      if (it.off) { P.additive(true); P.rect(0, 0, bw, bh, 200, 200, 210, 0.16 * (1 - u)); P.additive(false); continue; }
      const dtm0 = Math.min(dt, 0.05);
      if (c.dark && !it.amb) { const s = c.dark[0] * (u < 0.25 ? u / 0.25 : 1 - (u - 0.25) / 0.9 * 0.7); P.multiply(255 - (255 - c.dark[1]) * s, 255 - (255 - c.dark[2]) * s, 255 - (255 - c.dark[3]) * s); }
      P.additive(true);
      if (c.flash && !it.amb && u < 0.3) P.rect(0, 0, bw, bh, c.flash[0], c.flash[1], c.flash[2], 0.34 * (1 - u / 0.3));
      if (c.glow) P.rect(0, 0, bw, bh, c.glow[0], c.glow[1], c.glow[2], 0.16 * env);
      if (c.vig) { const a = 0.3 * env * (0.6 + 0.4 * Math.sin(u * 18)), t = 14 + 22 * env; P.rect(0, 0, bw, t, c.vig[0], c.vig[1], c.vig[2], a); P.rect(0, bh - t, bw, t, c.vig[0], c.vig[1], c.vig[2], a); P.rect(0, t, t, bh - 2 * t, c.vig[0], c.vig[1], c.vig[2], a); P.rect(bw - t, t, t, bh - 2 * t, c.vig[0], c.vig[1], c.vig[2], a); }
      if (c.wash) { const y = bh - (u * 1.3 * bh); P.rect(0, Math.max(0, y | 0), bw, bh, c.wash[0], c.wash[1], c.wash[2], 0.22 * env); P.rect(0, Math.max(0, y | 0), bw, 3, 220, 240, 255, 0.5 * env); }
      if (c.fog) { P.rect(0, 0, bw, bh, c.fog[0], c.fog[1], c.fog[2], 0.14 * env); }
      if (c.tint) P.rect(0, 0, bw, bh, c.tint[0] * 0.3 | 0, c.tint[1] * 0.3 | 0, c.tint[2] * 0.3 | 0, 0.25 * env);
      if (c.scan) { for (let y = ((u * 3 * bh) | 0) % 24; y < bh; y += 24) P.rect(0, y, bw, 3, c.scan[0], c.scan[1], c.scan[2], 0.28 * env); }
      if (c.glitch && (!it.amb || rnd() < 0.05)) { for (let q = 0; q < (it.amb ? 3 : 14); q++) { const y = (rnd() * bh) | 0, h = 1 + ((rnd() * 5) | 0), x = (rnd() * bw * 0.6) | 0; P.rect(x, y, 20 + rnd() * bw * 0.4, h, rnd() < 0.5 ? 255 : 40, rnd() < 0.5 ? 255 : 60, rnd() < 0.5 ? 255 : 90, 0.35 * env); } }
      if (c.ripple) { for (let q = 0; q < 3; q++) { const r = ((u * 1.4 + q / 3) % 1) * Math.max(bw, bh) * 0.7; for (let a = 0; a < 40; a++) { const th = a / 40 * 6.283; P.rect((bw / 2 + Math.cos(th) * r) | 0, (bh / 2 + Math.sin(th) * r * 0.65) | 0, 4, 2, c.ripple[0], c.ripple[1], c.ripple[2], 0.6 * env); } } }
      P.additive(false);
      if (c.invert) {                                                           // INVERSE PHOTOSYNTHESIS: a band of inverted palette sweeps across the map (once on the flip, then every few seconds)
        const wu = it.amb ? ((tm % 7) / 2.4) : u * 1.15; if (wu < 1) { const front = wu * (bw + 160) - 40, a0 = Math.max(0, front - 70) | 0, a1 = Math.min(bw, front) | 0; if (a1 > a0) P.invert(a0, 0, a1 - a0, bh, 0.95); if (!it.amb && a0 > 0) P.invert(0, 0, a0, bh, 0.4 * (1 - u)); }
      }
      if (c.sweep === 'snow' && !it.amb) {      // the snow front: tiles behind the diagonal front are repainted white, then the real snow layer (set by the kick) takes over
        const front = u * 1.15 * (bw + bh * 0.5), x0 = clamp(Math.floor(ox / TS) - 1, 0, N - 1), x1 = clamp(Math.floor((ox + bw) / TS) + 1, 0, N - 1), y0 = clamp(Math.floor(oy / TS) - 1, 0, N - 1), y1 = clamp(Math.floor((oy + bh) / TS) + 1, 0, N - 1), a = u < 0.65 ? 0.8 : 0.8 * (1 - (u - 0.65) / 0.35);
        for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) { const i = y * N + x; if (w.isWater[i] || w.terrain[i] === 4) continue; const px = x * TS - ox, py = y * TS - oy; if (px + py * 0.5 < front) P.spr('tb_snow_' + (w.varA[i] & 1), px, py, a); }
        P.additive(true); const fx0 = front - bh * 0.5; P.rect(Math.max(0, fx0 | 0), 0, 6, bh, 230, 245, 255, 0.5 * env); P.additive(false);
      }
      // particle emitters
      const dtm = dtm0, n = (c.rate || 0) * dtm * env * (it.amb ? 1 : 1.6), wx = () => ox + rnd() * bw, wy = () => oy + rnd() * bh;
      const emit = (cols, vy, vx, life, size) => spawn({ x: wx(), y: wy(), vx: vx + (rnd() - 0.5) * 8, vy, life, t: 0, col: pick(cols), s: size + 1 });
      for (let q = 0; q < n; q++) {
        if (c.rise) emit(c.rise, -(c.slow ? 14 : 34) - rnd() * 20, 0, 1.3, 2);
        if (c.float) emit(c.float, -10 - rnd() * 22, (rnd() - 0.5) * 12, 1.8, 2);
        if (c.dust) emit(c.dust, -12 - rnd() * 18, (rnd() - 0.5) * 24, 1.0, 2);
        if (c.sparks) { const p = { x: wx(), y: wy(), vx: (rnd() - 0.5) * 70, vy: -30 - rnd() * 60, life: 0.7, t: 0, col: pick(c.sparks), s: 1 }; spawn(p); }
        if (c.trees) { for (let tr = 0; tr < 8; tr++) { const x = (x0r(ox, bw) + rnd() * (bw / TS)) | 0, y = (y0r(oy, bh) + rnd() * (bh / TS)) | 0; if (x >= 0 && y >= 0 && x < N && y < N && w.tree[y * N + x]) { spawn({ x: x * TS + rnd() * TS, y: y * TS + rnd() * TS, vx: 0, vy: -26, life: 1.1, t: 0, col: pick(c.rise), s: 2 }); break; } } }
      }
      if (c.flakes) for (let q = 0; q < c.flakes * dtm * 2.2 * env; q++) spawn({ x: wx(), y: oy - 4, vx: 20 + rnd() * 20, vy: 50 + rnd() * 50, life: 1.4, t: 0, col: [235, 245, 255], s: 2 });
      if (c.redrain) for (let q = 0; q < 380 * dtm * env; q++) spawn({ x: wx() + 40, y: oy - 6, vx: -40, vy: 240 + rnd() * 90, life: 0.9, t: 0, col: [215, 25, 45], s: 1, h: 3 });
      if (c.helix && !(it.amb && rnd() > 0.1)) for (let q = 0; q < 3; q++) { const ph = (it.amb ? tm * 5 : u * 9) + q * 2.1, r = 26 + 14 * Math.sin(u * 3); for (const sgn of [1, -1]) spawn({ x: ox + bw / 2 + Math.cos(ph) * r * sgn, y: oy + bh * (it.amb ? (tm * 0.2) % 1 : (1 - u * 1.1)) + q * 14, vx: 0, vy: -20, life: 0.9, t: 0, col: sgn > 0 ? [120, 255, 230] : [255, 220, 110], s: 2 }); }
      if (c.burst && !it.amb && u < 0.5) for (const pt of F.pts) { if (rnd() < 0.55) { const ang = rnd() * 6.283, sp = 20 + rnd() * 50; spawn({ x: pt[0] * TS + 8, y: pt[1] * TS + 8, vx: Math.cos(ang) * sp, vy: Math.sin(ang) * sp - 20, life: 0.8, t: 0, col: pick(c.burst), s: 2 }); } }
      if (c.stars && !it.amb && u < 0.9) for (let q = 0; q < c.stars * dtm * 3; q++) spawn({ x: wx(), y: wy(), vx: 0, vy: 0, life: 0.9, t: 0, col: [220, 230, 255], s: 1, tw: true });
      if (c.fog) for (let q = 0; q < 90 * dtm * env; q++) spawn({ x: wx(), y: wy(), vx: 8 + rnd() * 8, vy: -6, life: 1.6, t: 0, col: [120, 200, 70], s: 3 });
    }
    // draw + advance particles (additive glow for sparks, plain for rain / flakes)
    P.additive(true);
    for (let k = F.parts.length - 1; k >= 0; k--) { const p = F.parts[k]; p.t += dt; if (p.t > p.life) { F.parts.splice(k, 1); continue; } p.x += p.vx * dt; p.y += p.vy * dt; const a = (1 - p.t / p.life) * (p.tw ? 0.4 + 0.6 * Math.abs(Math.sin(p.t * 20 + p.x)) : 1); P.rect(Math.round(p.x - ox), Math.round(p.y - oy), p.s, p.h || p.s, p.col[0], p.col[1], p.col[2], a); }
    P.additive(false);
  };
  const x0r = (ox, bw) => Math.floor(ox / TS), y0r = (oy, bh) => Math.floor(oy / TS);
  F.add = spawn;
  F.hasShake = id => !!(FX[id] && FX[id].shake);
})(typeof globalThis !== 'undefined' ? globalThis : window);
