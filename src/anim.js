/* anim.js - behaviour animation by MOVING the existing creature sprites (no new drawn art): squash/stretch, lunges, bobbing, belly-up, flashes,
 * plus the existing emote sprites (alert / sleep / love). Reads the sim's snapshot arrays (mode, en, age...) and a little world context.
 * modes from the sim: 0 wander, 1 graze, 2 flee/hunt, 3 drink, 4 sleep. Eggs are organisms with gen > 0 and age < WW.EGG_T. */
(function (G) {
  const WW = G.WW = G.WW || {}, TS = 16, N = 128, A = WW.anim = { ghosts: [], emotes: [], rings: [], st: null }, EGG_T = WW.EGG_T = 180;
  const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
  A.cine = null;
  A.hides = id => !!(A.cine && A.cine.id === id && A.cine.t < A.cine.tEmerge);
  A.reset = () => { A.cine = null; A.ghosts.length = 0; A.emotes.length = 0; A.rings.length = 0; A.st = null; };
  const ensure = n => { if (A.st && A.st.n >= n) return; A.st = { n, id: new Uint32Array(n), alive: new Uint8Array(n), en: new Float32Array(n), x: new Float32Array(n), y: new Float32Array(n), mode: new Uint8Array(n), flash: new Float32Array(n), lay: new Float32Array(n), alert: new Float32Array(n), lastF: new Array(n).fill(null), lastFlip: new Uint8Array(n), lastSc: new Float32Array(n), puff: new Float32Array(n), bit: new Float32Array(n), ring: new Float32Array(n), vis: new Uint8Array(n) }; };
  /* once per frame, before drawing: births (parent lays / mates), deaths (ghosts), hits */
  A.update = function (R, w, tm, dt) {
    const o = w.o; ensure(o.x.length); const s = A.st, hw = o.hw;
    for (let i = 0; i < hw; i++) {
      const was = s.alive[i] && s.id[i] === o.id[i], is = o.alive[i];
      if (s.alive[i] && !was || (s.alive[i] && was && !is)) {                                   // death: the creature tips over and fades
        if (s.vis[i] && s.lastF[i] && A.ghosts.length < 80) A.ghosts.push({ x: s.x[i], y: s.y[i], f: s.lastF[i], flip: s.lastFlip[i], sc: s.lastSc[i], t0: tm, en: s.en[i] });
        s.alive[i] = 0;
      }
      if (!is) continue;
      if (!was) {                                                                               // a new organism: an egg was laid, the nearest adult of its kind did it
        if (o.gen[i] > 0 && o.age[i] < 40) { let bj = -1, bd = 9; for (let j = 0; j < hw; j++) if (j !== i && o.alive[j] && o.sp[j] === o.sp[i] && o.age[j] > 100) { const d = (o.x[j] - o.x[i]) ** 2 + (o.y[j] - o.y[i]) ** 2; if (d < bd) { bd = d; bj = j; } } if (bj >= 0) { s.lay[bj] = tm + 1.1; if (A.emotes.length < 40) A.emotes.push({ x: o.x[bj], y: o.y[bj], t0: tm, life: 1.3, spr: 'ui_emote_love' }); } }
        s.alive[i] = 1; s.id[i] = o.id[i]; s.en[i] = o.en[i]; s.mode[i] = o.mode[i]; s.flash[i] = 0; s.lastF[i] = null;
      } else {
        const d = s.en[i] - o.en[i]; if (d > 0.6 && !(d > 3.2 && d < 4.4)) s.flash[i] = tm + 0.2;
        if (o.mode[i] === 2 && s.mode[i] !== 2 && o.sp[i] === 0) s.alert[i] = tm + 0.9;
        s.en[i] = o.en[i]; s.mode[i] = o.mode[i];
      }
      s.x[i] = o.x[i]; s.y[i] = o.y[i]; s.vis[i] = 0;
    }
  };
  const P0 = { anim: 'idle', rate: 1.6, sw: 1, sh: 1, dx: 0, dy: 0, flipOv: false, flash: false, emote: null, tint: null, egg: false };
  /* the pose of organism i this frame; returns a shared scratch object */
  A.pose = function (R, w, i, tm, flip) {
    const o = w.o, s = A.st, F = WW.fx, p = P0; p.anim = 'idle'; p.rate = 1.6; p.sw = 1; p.sh = 1; p.dx = 0; p.dy = 0; p.flipOv = false; p.flash = false; p.emote = null; p.tint = null; p.egg = false; p.vflip = false;
    const sp = o.sp[i], mode = o.mode[i], x = o.x[i], y = o.y[i], tx = clamp(x | 0, 0, N - 1), ty = clamp(y | 0, 0, N - 1), tile = ty * N + tx, fx = Math.cos(o.ang[i]), fy = Math.sin(o.ang[i]), face = fx < 0 ? -1 : 1, ph = tm + i * 0.37;
    if (A.cine && A.cine.id === o.id[i] && A.cine.t >= A.cine.tEmerge) { const u = clamp((A.cine.t - A.cine.tEmerge) / 0.7, 0, 1); p.sh = 0.3 + 0.7 * u; p.sw = 1.3 - 0.3 * u; p.flash = u < 0.5; return p; }   // hatching: the new creature unfolds out of the shell
    if (o.gen[i] > 0 && o.age[i] < EGG_T) { p.egg = true; return p; }
    if (o.gen[i] > 0 && o.age[i] < EGG_T + 24) { const u = (o.age[i] - EGG_T) / 24; p.sh = 0.35 + 0.65 * u; p.sw = 1.25 - 0.25 * u; }       // just hatched: unfolds out of the shell
    let burning = false; for (let dy = -2; dy <= 2 && !burning; dy++) for (let dx = -2; dx <= 2; dx++) { const xx = tx + dx, yy = ty + dy; if (xx >= 0 && yy >= 0 && xx < N && yy < N && w.fire[yy * N + xx] > 0.05) { burning = true; break; } }
    const T = w.temp[tile], cold = T < o.opt[i] - o.tol[i] - 1, moving = R.mv && tm - R.mv[i] < 0.22;
    if (s.flash[i] > tm) p.flash = true;
    if (s.lay[i] > tm) { p.sh = 0.78; p.sw = 1.12; p.emote = null; return p; }
    if (burning) { p.anim = 'walk'; p.rate = 16; p.dx = ((tm * 40) | 0) % 2 ? 1 : -1; p.sh = 0.95; p.emote = 'ui_emote_alert'; p.tint = [255, 120, 30]; if (F && Math.random() < 0.3) F.add({ x: x * TS, y: y * TS - 6, vx: (Math.random() - 0.5) * 20, vy: -30, life: 0.5, t: 0, col: [255, 160, 60], s: 1 }); return p; }
    if (mode === 4 && sp === 0) { p.sh = 0.6; p.sw = 1.14; p.rate = 0.7; p.emote = 'ui_emote_sleep'; return p; }                                   // asleep: squashed flat, zZ
    if (mode === 3 && sp === 0) {                                                                                                                   // drinking: head dips, ripples on the water
      p.sh = 0.82 + 0.08 * Math.sin(ph * 7); p.dx = face; p.rate = 2;
      if (s.ring[i] < tm) { s.ring[i] = tm + 0.7; let bx = -1, by = -1, bd = 1e9; for (let dy = -2; dy <= 2; dy++) for (let dx = -2; dx <= 2; dx++) { const xx = tx + dx, yy = ty + dy; if (xx >= 0 && yy >= 0 && xx < N && yy < N && w.isWater[yy * N + xx]) { const d = dx * dx + dy * dy - (dx * face > 0 ? 1.5 : 0); if (d < bd) { bd = d; bx = xx; by = yy; } } } if (bx >= 0 && A.rings.length < 40) A.rings.push({ x: bx * TS + 8, y: by * TS + 9, t0: tm }); }
      return p;
    }
    if (sp === 0 && mode === 2) {                                                                                                                   // fleeing: flat out, dust kicked up, alert mark
      p.anim = 'walk'; p.rate = 13; p.sw = 1.1; p.sh = 0.93; if (s.alert[i] > tm) p.emote = 'ui_emote_alert';
      if (s.puff[i] < tm && F) { s.puff[i] = tm + 0.1; F.add({ x: x * TS - fx * 4, y: y * TS + 1, vx: -fx * 14, vy: -9, life: 0.45, t: 0, col: [165, 145, 105], s: 2 }); }
      return p;
    }
    if (sp === 1 && mode === 2) {                                                                                                                   // hunting: crouch, then pounce when the prey is close
      let bd = 49; for (let j = 0; j < o.hw; j++) if (o.alive[j] && o.sp[j] === 0) { const d = (o.x[j] - x) ** 2 + (o.y[j] - y) ** 2; if (d < bd) bd = d; }
      if (bd < 5) { p.anim = 'walk'; p.rate = 16; p.sw = 1.3; p.sh = 0.86; p.dx = face * 2; if (s.puff[i] < tm && F) { s.puff[i] = tm + 0.08; F.add({ x: x * TS - fx * 5, y: y * TS + 1, vx: -fx * 16, vy: -10, life: 0.4, t: 0, col: [165, 145, 105], s: 2 }); } }
      else { p.anim = 'walk'; p.rate = 4; p.sw = 1.12; p.sh = 0.7; }
      return p;
    }
    if (sp === 0 && mode === 1 && w.veg[tile] > 0.1 && !moving) {                                                                                  // grazing: head dips, green bits fly
      p.sh = 0.84 + 0.1 * Math.sin(ph * 8); p.dx = face; p.rate = 3; if (s.bit[i] < tm && F) { s.bit[i] = tm + 0.35; F.add({ x: x * TS + face * 5, y: y * TS - 2, vx: face * 10 + (Math.random() - 0.5) * 12, vy: -22, life: 0.5, t: 0, col: [120, 200, 70], s: 1 }); }
      return p;
    }
    if (cold) { p.dx = ((tm * 30 + i) | 0) % 2 ? 1 : -1; p.sh = 0.95; if (s.bit[i] < tm && F) { s.bit[i] = tm + 0.5; F.add({ x: x * TS + (Math.random() - 0.5) * 8, y: y * TS - 8, vx: 0, vy: -8, life: 0.6, t: 0, col: [150, 210, 255], s: 1 }); } }     // shivering
    if (moving) { p.anim = 'walk'; p.rate = 8; return p; }
    p.sh = Math.sin(ph * 2.2) > 0.5 ? 0.92 : 1;                                                                                                      // idle: breathing...
    p.flipOv = ((ph * 0.23) % 1) < 0.1;                                                                                                              // ...and a look-around now and then
    return p;
  };
  /* after the creatures: ghosts, timed emotes, water rings */
  A.drawAfter = function (P, R, w, ox, oy, tm, dt) {
    const FR = WW.Art.frames, c = A.cine;
    if (c && c.t < c.tEmerge + 0.7) {                                                         // HATCH: an egg (or spore pod) wobbles, cracks, bursts
      const f = FR[c.kind === 'pod' ? 'pr_spore' : 'pr_egg'], fn = FR.pr_nest, t = c.t, ex = Math.round(c.x * TS - ox), ey = Math.round(c.y * TS - oy + 3), F = WW.fx;
      const wobU = clamp((t - c.tWobble) / (c.tCrack - c.tWobble), 0, 1), crU = clamp((t - c.tCrack) / (c.tEmerge - c.tCrack), 0, 1);
      if (c.kind !== 'pod' && fn) P.frameX(fn, ex - (fn[2] >> 1), ey - fn[3] + 2, { sc: 1 });
      if (f && t < c.tEmerge) {
        const amp = t < c.tWobble ? 0 : 1 + Math.round(wobU * 3 + crU * 3), wob = Math.round(Math.sin(t * (10 + wobU * 22 + crU * 30)) * amp), sq = 1 - 0.06 * Math.abs(Math.sin(t * 9)) * wobU, base = c.kind === 'pod' ? 2 : 3;
        P.frameX(f, ex - (f[2] >> 1) + wob, ey - Math.round(f[3] * sq) - base, { sc: 1, sh: sq });
        if (crU > 0) { const cx = ex + wob, top = ey - f[3] - base + 1, n = Math.ceil(crU * 7); for (let k = 0; k < n; k++) P.rect(cx - 1 + ((k % 2) ? 2 : -1), top + 2 + k, 2, 1, 70, 45, 30, 1); P.additive(true); P.rect(cx - 6, top - 1, 12, f[3] + 2, 255, 245, 200, 0.12 + 0.5 * Math.pow(crU, 3)); P.additive(false); }
        if (c.kind === 'pod' && F && Math.random() < 0.3 + wobU) F.add({ x: c.x * TS + (Math.random() - 0.5) * 8, y: c.y * TS - 6, vx: (Math.random() - 0.5) * 14, vy: -14, life: 0.9, t: 0, col: [150, 255, 120], s: 2 });
      } else if (t >= c.tEmerge && !c.burst) {
        c.burst = true; if (F) for (let k = 0; k < 40; k++) { const a = k / 40 * 6.283, sp = 24 + Math.random() * 40; F.add({ x: c.x * TS, y: c.y * TS - 6, vx: Math.cos(a) * sp, vy: Math.sin(a) * sp - 16, life: 0.9, t: 0, col: k % 3 ? [255, 245, 200] : c.kind === 'pod' ? [150, 255, 120] : [235, 225, 195], s: 2 }); }
      }
    }
    for (let k = A.ghosts.length - 1; k >= 0; k--) {
      const g = A.ghosts[k], u = (tm - g.t0) / 1.7; if (u >= 1) { A.ghosts.splice(k, 1); continue; }
      const f = FR[g.f]; if (!f) { A.ghosts.splice(k, 1); continue; }
      const sh = u < 0.12 ? 1 : 0.8, sw = u < 0.12 ? 1.05 : 1.12, fw = Math.round(f[2] * g.sc * sw), fh = Math.round(f[3] * g.sc * sh), sx = Math.round(g.x * TS - ox - fw / 2), sy = Math.round(g.y * TS - oy - fh + 3), al = u < 0.5 ? 1 : 1 - (u - 0.5) / 0.5;
      P.frameX(f, sx, sy, { flip: g.flip, sw, sc: g.sc, sh, vflip: u > 0.1, al });
      if (u < 0.2) { P.additive(true); P.frameX(f, sx, sy, { flip: g.flip, sc: g.sc, sh, al: 1 - u / 0.2 }); P.additive(false); }
    }
    for (let k = A.emotes.length - 1; k >= 0; k--) { const e = A.emotes[k], u = (tm - e.t0) / e.life; if (u >= 1) { A.emotes.splice(k, 1); continue; } const f = FR[e.spr]; if (f) P.frameX(f, Math.round(e.x * TS - ox - f[2] * 0.35), Math.round(e.y * TS - oy - 11 - u * 8 - f[3] * 0.35), { sc: 0.7, al: u < 0.7 ? 1 : 1 - (u - 0.7) / 0.3 }); }
    P.additive(true);
    for (let k = A.rings.length - 1; k >= 0; k--) { const r = A.rings[k], u = (tm - r.t0) / 1.0; if (u >= 1) { A.rings.splice(k, 1); continue; } const rad = 2 + u * 7, a = 0.7 * (1 - u); for (let q = 0; q < 12; q++) { const th = q / 12 * 6.283; P.rect(Math.round(r.x - ox + Math.cos(th) * rad), Math.round(r.y - oy + Math.sin(th) * rad * 0.55), 1, 1, 200, 230, 255, a); } }
    P.additive(false);
  };
})(typeof globalThis !== 'undefined' ? globalThis : window);
