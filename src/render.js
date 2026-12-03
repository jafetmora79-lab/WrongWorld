/* render.js - sprite compositing. The simulation decides WHAT is where; this only chooses which pre-made pixel art to place.
 * Everything is drawn into a small native-resolution buffer (art pixels) and upscaled by an integer factor with nearest-neighbour. */
(function (G) {
  const WW = G.WW = G.WW || {}, N = 128, NN = N * N, T = WW.T, TS = 16, WORLD = N * TS;
  const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
  const pack = (r, g, b, a) => ((a === undefined ? 255 : a) << 24 | b << 16 | g << 8 | r) >>> 0;

  /* ------------------------------------------------------------ atlas */
  const Art = WW.Art = { ready: false, frames: null, atlas: null, mir: null };
  Art.load = function () {
    return new Promise(res => {
      const im = new Image(); im.onload = () => {
        const c = document.createElement('canvas'); c.width = im.width; c.height = im.height; const g = c.getContext('2d', { willReadFrequently: true }); g.drawImage(im, 0, 0);
        Art.atlas = c; Art.data = g.getImageData(0, 0, c.width, c.height).data; Art.frames = WW_ATLAS.frames;
        const m = document.createElement('canvas'); m.width = c.width; m.height = c.height; const mg = m.getContext('2d');          // mirrored copy (animals facing left)
        for (const [n, f] of Object.entries(Art.frames)) if (n.startsWith('a_') || n.startsWith('c_') || n.startsWith('p_')) { mg.save(); mg.translate(f[0] + f[2], f[1]); mg.scale(-1, 1); mg.drawImage(c, f[0], f[1], f[2], f[3], 0, 0, f[2], f[3]); mg.restore(); }
        Art.mir = m; Art.ready = true; res();
      }; im.src = WW_ATLAS.png;
    });
  };
  Art.tile = function (name) { const f = Art.frames[name], out = new Uint32Array(f[2] * f[3]), d = Art.data, W = Art.atlas.width; for (let y = 0; y < f[3]; y++) for (let x = 0; x < f[2]; x++) { const o = ((f[1] + y) * W + f[0] + x) * 4; out[y * f[2] + x] = pack(d[o], d[o + 1], d[o + 2], d[o + 3]); } return out; };
  function spr(ctx, name, x, y, alpha, mirror) { const f = Art.frames[name]; if (!f) return; if (alpha !== undefined && alpha < 1) ctx.globalAlpha = alpha; ctx.drawImage(mirror ? Art.mir : Art.atlas, f[0], f[1], f[2], f[3], x | 0, y | 0, f[2], f[3]); if (alpha !== undefined && alpha < 1) ctx.globalAlpha = 1; }
  WW.spr = spr;

  /* ------------------------------------------------------------ static terrain with organic transitions (built once per world) */
  const KEY = ['t_deep', 't_shallow', 't_sand', 't_grass', 't_rock'], PRIO = [0, 1, 2, 3, 4];
  const kindOf = t => t === T.DEEP ? 0 : (t === T.SHALLOW || t === T.RIVER) ? 1 : t === T.SAND ? 2 : t === T.GRASS ? 3 : 4;
  WW.buildBase = function (w) {
    const tiles = KEY.map(k => [0, 1, 2, 3].map(v => Art.tile(k + '_' + v))), S = WORLD, cv = document.createElement('canvas'); cv.width = cv.height = S;
    const ctx = cv.getContext('2d'), id = ctx.createImageData(S, S), u = new Uint32Array(id.data.buffer), hash2 = WW.hash2, FOAM = pack(120, 190, 205), kinds = new Uint8Array(NN);
    for (let i = 0; i < NN; i++) kinds[i] = kindOf(w.terrain[i]);
    const kAt = (x, y, d) => (x < 0 || y < 0 || x >= N || y >= N) ? d : kinds[y * N + x];
    const NB = [[-1, -1], [0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1], [1, 1]];
    for (let ty = 0; ty < N; ty++) for (let tx = 0; tx < N; tx++) {
      const i = ty * N + tx, k0 = kinds[i], v = w.varA[i] & 3, nbk = NB.map(([dx, dy]) => kAt(tx + dx, ty + dy, k0));
      let any = false; for (let n = 0; n < 8; n++) if (nbk[n] !== k0) { any = true; break; }
      for (let py = 0; py < TS; py++) for (let px = 0; px < TS; px++) {
        const wx = tx * TS + px, wy = ty * TS + py; let col = tiles[k0][v][py * TS + px];
        if (any) {
          const nm = 0.6 * hash2(wx >> 1, wy >> 1) + 0.4 * hash2((wx >> 2) + 77, (wy >> 2) + 31), thr = 1.3 + 3.4 * nm;
          let bestD = 99, bestK = -1, landD = 99;
          for (let n = 0; n < 8; n++) {
            const kk = nbk[n]; if (kk === k0) continue; const dx = NB[n][0], dy = NB[n][1];
            const ddx = dx < 0 ? px + 0.5 : dx > 0 ? TS - px - 0.5 : 99, ddy = dy < 0 ? py + 0.5 : dy > 0 ? TS - py - 0.5 : 99, d = Math.min(ddx, ddy) < 99 && ddx < 99 && ddy < 99 ? Math.hypot(ddx, ddy) : Math.min(ddx, ddy);
            if (PRIO[kk] > PRIO[k0]) { if (d < thr && d < bestD) { bestD = d; bestK = kk; } if (k0 <= 1 && kk >= 2 && d < landD) landD = d; }
          }
          if (bestK >= 0) col = tiles[bestK][(v + (wx >> 4)) & 3][py * TS + px];
          else if (k0 <= 1 && landD < thr + 1.5) col = FOAM;                                                    // foam line where water meets land
        }
        u[wy * S + wx] = col;
      }
    }
    ctx.putImageData(id, 0, 0); return cv;
  };

  /* ------------------------------------------------------------ the renderer */
  const VARS = ['green', 'fluff', 'glow', 'ash', 'fox', 'crystal', 'wyvern', 'aqua'];
  function variantOf(w, o, i) {            // look follows the genome: cold-adapted herds grow fur, hot ones armour; big predators grow wings
    const sp = o.sp[i];
    if (sp === 0) return w.law.night ? 'glow' : o.opt[i] < 8 ? 'fluff' : o.opt[i] > 20 ? 'ash' : 'green';
    if (sp === 1) return o.size[i] >= 1.25 ? 'wyvern' : 'fox';
    return 'crystal';
  }
  WW.variantOf = variantOf;
  const R = WW.Renderer = function (canvas) {
    this.canvas = canvas; this.ctx = canvas.getContext('2d'); this.buf = document.createElement('canvas'); this.bctx = this.buf.getContext('2d');
    this.scale = 2; this.cx = WORLD / 2; this.cy = WORLD / 2; this.base = null; this.parts = []; this.drops = []; this.time = 0; this.rowLists = null; this.sel = null; this.mm = document.createElement('canvas'); this.mm.width = this.mm.height = 128; this.mmData = this.mm.getContext('2d').createImageData(128, 128); this.mmFrame = 0;
  };
  R.prototype.resize = function () { const c = this.canvas, dpr = 1; c.width = c.clientWidth * dpr; c.height = c.clientHeight * dpr; this.buf.width = Math.ceil(c.width / this.scale); this.buf.height = Math.ceil(c.height / this.scale); this.clampCam(); };
  R.prototype.setScale = function (s, ax, ay) {            // zoom about a screen point
    const old = this.scale; s = clamp(s, 1, 8); if (s === old) return; const wx = this.cx + (ax - this.canvas.width / 2) / old, wy = this.cy + (ay - this.canvas.height / 2) / old; this.scale = s;
    this.cx = wx - (ax - this.canvas.width / 2) / s; this.cy = wy - (ay - this.canvas.height / 2) / s; this.resize();
  };
  R.prototype.clampCam = function () { const hw = this.buf.width / 2, hh = this.buf.height / 2; this.cx = clamp(this.cx, Math.min(hw - 6, WORLD / 2), Math.max(WORLD - hw + 6, WORLD / 2)); this.cy = clamp(this.cy, Math.min(hh - 6, WORLD / 2), Math.max(WORLD - hh + 6, WORLD / 2)); };
  R.prototype.screenToTile = function (sx, sy) { const wx = this.cx + (sx - this.canvas.width / 2) / this.scale, wy = this.cy + (sy - this.canvas.height / 2) / this.scale; return [wx / TS, wy / TS]; };
  R.prototype.newWorld = function (w) { this.base = WW.buildBase(w); this.parts.length = 0; this.mmFrame = 0; };

  /* painters: the scene is described once (draw) and rendered either by Canvas2D (fallback) or WebGL2 instanced quads (gl.js) */
  function Paint2D(r) { this.r = r; }
  Paint2D.prototype = {
    begin(bw, bh, ox, oy) { const bc = this.bc = this.r.bctx; this.bw = bw; this.bh = bh; bc.imageSmoothingEnabled = false; bc.fillStyle = '#060f26'; bc.fillRect(0, 0, bw, bh); bc.drawImage(this.r.base, ox, oy, bw, bh, 0, 0, bw, bh); },
    spr(name, x, y, a) { spr(this.bc, name, x, y, a); },
    frame(f, x, y, flip) { this.bc.drawImage(flip ? Art.mir : Art.atlas, f[0], f[1], f[2], f[3], x, y, f[2], f[3]); },
    rect(x, y, w, h, r, g, b, a) { const bc = this.bc; bc.fillStyle = 'rgba(' + r + ',' + g + ',' + b + ',' + a + ')'; bc.fillRect(x, y, w, h); },
    additive(on) { this.bc.globalCompositeOperation = on ? 'lighter' : 'source-over'; },
    multiply(r, g, b) { const bc = this.bc; bc.globalCompositeOperation = 'multiply'; bc.fillStyle = 'rgb(' + (r | 0) + ',' + (g | 0) + ',' + (b | 0) + ')'; bc.fillRect(0, 0, this.bw, this.bh); },
    strokeRect(x, y, w, h, r, g, b, a) { const bc = this.bc; bc.strokeStyle = 'rgb(' + r + ',' + g + ',' + b + ')'; bc.lineWidth = 1; bc.globalAlpha = a; bc.strokeRect(x + 0.5, y + 0.5, w - 1, h - 1); bc.globalAlpha = 1; },
    end() { const r = this.r, c = r.ctx; c.imageSmoothingEnabled = false; c.clearRect(0, 0, r.canvas.width, r.canvas.height); c.drawImage(r.buf, 0, 0, this.bw * r.scale, this.bh * r.scale); }
  };
  WW.Paint2D = Paint2D;

  R.prototype.draw = function (w, dt) {
    const P = this.painter || (this.painter = new Paint2D(this)), bw = this.buf.width, bh = this.buf.height, tm = this.time += dt, ox = Math.round(this.cx - bw / 2), oy = Math.round(this.cy - bh / 2);
    P.begin(bw, bh, ox, oy);
    const x0 = clamp(Math.floor(ox / TS) - 1, 0, N - 1), x1 = clamp(Math.floor((ox + bw) / TS) + 1, 0, N - 1), y0 = clamp(Math.floor(oy / TS) - 2, 0, N - 1), y1 = clamp(Math.floor((oy + bh) / TS) + 2, 0, N - 1);
    const terrain = w.terrain, temp = w.temp, veg = w.veg, varA = w.varA, wf = (tm * 4) | 0;
    // ---- ground pass
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
      const i = y * N + x, t = terrain[i], px = x * TS - ox, py = y * TS - oy, v = varA[i], T1 = temp[i];
      if (t === T.DEEP || t === T.SHALLOW) { P.spr('o_wave_' + ((wf + (v & 3)) & 3), px, py, 0.5); if (T1 < -1) P.spr('o_ice_' + (v & 1), px, py, clamp((-T1 - 1) / 3, 0, 0.92)); continue; }
      if (t === T.RIVER) { const f = w.flow[i]; P.spr((f === 0 || f === 2 ? 'o_curh_' : 'o_curv_') + ((wf + (v & 3)) & 3), px, py, 0.75); if (T1 < -1) P.spr('o_ice_' + (v & 1), px, py, clamp((-T1 - 1) / 3, 0, 0.92)); continue; }
      const b = w.burnt[i]; if (b > 0.04) P.spr('o_ash_' + (v % 3), px, py, Math.min(1, b * 1.2));
      if (t === T.GRASS || t === T.SAND) {
        const vg = veg[i], lvl = vg < 0.1 ? 0 : vg < 0.33 ? 1 : vg < 0.62 ? 2 : 3; if (lvl && !(t === T.SAND && lvl > 1)) P.spr('o_grass' + lvl + '_' + (v % 3), px, py, t === T.SAND ? 0.8 : 1);
        const dc = w.decor[i]; if (dc && vg > 0.35 && b < 0.2 && !w.tree[i]) P.spr(dc === 1 ? 'o_flower_r' : dc === 2 ? 'o_flower_y' : dc === 3 ? 'o_flower_b' : dc === 4 ? 'o_mush_' + (v & 1) : 'o_bush_' + (v & 1), px, py);
      }
      const sn = w.snow[i]; if (sn > 0.08) { P.spr('o_snow1_' + (v % 3), px, py, Math.min(1, sn * 2)); if (sn > 0.5) P.spr('o_snow2_' + (v % 3), px, py, Math.min(1, (sn - 0.5) * 2.2)); }
      else if (T1 < 2 && t !== T.ROCK) P.spr('o_frost_' + (v % 3), px, py, clamp((2 - T1) / 5, 0, 0.9));
    }
    // ---- organisms bucketed by tile row
    const night0 = clamp(1 - w.sun * 1.25, 0, 1), o = w.o, rows = this.rowLists || (this.rowLists = []); for (let r = 0; r < N; r++) { if (rows[r]) rows[r].length = 0; else rows[r] = []; }
    for (let i = 0; i < o.hw; i++) if (o.alive[i]) { const ty = o.y[i] | 0; if (ty >= y0 && ty <= y1) rows[ty].push(i); }
    // ---- tall pass (row by row: later rows overlap earlier ones)
    const fl = Art.frames;
    for (let y = y0; y <= y1; y++) {
      for (let x = x0; x <= x1; x++) {
        const i = y * N + x, t = terrain[i], px = x * TS - ox, py = y * TS - oy, v = varA[i];
        if (t === T.ROCK) { P.spr('s_mount_' + (v & 3), px - 4, py - 8); if (temp[i] < 3) P.spr('s_mountsnow_' + (v & 3), px - 4, py - 8); }
        if (w.tree[i]) { const tv = v % 5; P.spr('s_tree_' + tv, px - 4, py - 12); const sn = w.snow[i]; if (sn > 0.25) P.spr('s_treesnow_' + tv, px - 4, py - 12, Math.min(1, sn * 1.4)); }
        else if (w.burnt[i] > 0.5 && (v & 3) === 0 && t === T.GRASS) P.spr('s_stump', px - 4, py - 12);
        const c = w.crystal[i]; if (c > 0.4) P.spr(c < 2.5 ? 'o_crystal_s_' + (v % 3) : c < 6 ? 'o_crystal_m_' + (v % 3) : 'o_crystal_l_' + (v & 1), c < 2.5 ? px : c < 6 ? px : px - 4, c < 2.5 ? py : c < 6 ? py - 6 : py - 14);
        if (w.fire[i] > 0) { P.spr('o_fire_' + (((tm * 9) | 0) + v) % 4, px, py - 6, 1); if (Math.random() < 0.08 && this.parts.length < 400) this.parts.push({ x: x * TS + 4 + Math.random() * 8, y: y * TS + 2, vx: (Math.random() - 0.5) * 8, vy: -(10 + Math.random() * 16), life: 0.8 + Math.random() * 0.8, t: 0 }); }
      }
      for (const i of (this.show ? [] : rows[y])) {
        const sp = o.sp[i], look = WW.lookOf && WW.lookOf(w, o.lin[i]), vr = look ? look.body : variantOf(w, o, i); if (!this.px) { this.px = new Float32Array(o.x.length); this.py = new Float32Array(o.x.length); this.mv = new Float32Array(o.x.length); }
        if (this.px[i] && (Math.abs(o.x[i] - this.px[i]) + Math.abs(o.y[i] - this.py[i])) > 0.0004) this.mv[i] = tm; this.px[i] = o.x[i]; this.py[i] = o.y[i];
        const moving = tm - this.mv[i] < 0.22, anim = (vr === 'green' && o.mode[i] === 1 && !moving) ? 'eat' : moving ? 'walk' : 'idle';
        const nf = anim === 'walk' ? 6 : 4, fr = anim === 'walk' ? ((tm * 10 + i) | 0) % 6 : anim === 'eat' ? ((tm * 3 + i) | 0) % 4 : ((tm * 2.2 + i * 0.37) | 0) % 4, f = fl['c_' + vr + '_' + anim + '_' + fr % nf]; if (!f) continue;
        const sx = Math.round(o.x[i] * TS - ox - f[2] / 2), sy = Math.round(o.y[i] * TS - oy - f[3] + 3), flip = Math.cos(o.ang[i]) < 0;
        P.rect(sx + (f[2] >> 2), sy + f[3] - 3, f[2] >> 1, 2, 0, 0, 0, 0.28);
        if (vr === 'glow' || vr === 'crystal') { P.additive(true); P.rect(sx + 3, sy + 3, f[2] - 6, f[3] - 6, vr === 'glow' ? 64 : 138, vr === 'glow' ? 255 : 95, vr === 'glow' ? 208 : 224, (0.10 + 0.05 * Math.sin(tm * 3 + i)) * (0.4 + night0 * 1.2)); P.additive(false); }
        P.frame(f, sx, sy, flip);
        if (look && look.marks.length) for (const mk of look.marks) { const mf = fl[mk], a = WW.markAnchor(look.plan, mk); if (!mf) continue; const mx = Math.round(a[0] * f[2]); P.frame(mf, flip ? sx + f[2] - mx - mf[2] : sx + mx, sy + Math.round(a[1] * f[3]) + (anim === 'walk' && (fr & 1) ? 1 : 0), flip); }
      }
    }
    // ---- showcase: all eight creatures parading, to inspect the art live (WW.showcase(true))
    if (this.show) for (const c of this.show) {
      if (!c.t0) c.t0 = tm; c.x += c.dir * c.sp * dt; if (c.x > c.x1) c.dir = -1; else if (c.x < c.x0) c.dir = 1; const k = ((tm * 10) | 0) % 6, id = ((tm * 2.2) | 0) % 4;
      const anim = c.mode === 'idle' ? 'idle' : 'walk', f = fl['c_' + c.name + '_' + anim + '_' + (anim === 'walk' ? k : id)]; if (!f) continue;
      const sx = Math.round(c.x * TS - ox - f[2] / 2), sy = Math.round(c.y * TS - oy - f[3] + 3);
      P.rect(sx + (f[2] >> 2), sy + f[3] - 3, f[2] >> 1, 2, 0, 0, 0, 0.28); P.frame(f, sx, sy, c.dir < 0);
    }
    // ---- embers
    P.additive(true);
    for (let k = this.parts.length - 1; k >= 0; k--) { const p = this.parts[k]; p.t += dt; if (p.t > p.life) { this.parts.splice(k, 1); continue; } p.x += p.vx * dt; p.y += p.vy * dt; const a = 1 - p.t / p.life; if (a > 0.5) P.rect(Math.round(p.x - ox), Math.round(p.y - oy), 1, 1, 255, 190, 70, a); else P.rect(Math.round(p.x - ox), Math.round(p.y - oy), 1, 1, 220, 70, 20, Math.min(1, a * 1.4)); }
    P.additive(false);
    // ---- lighting: day/night tint (multiply), then luminous things (additive)
    const sun = w.sun, night = clamp(1 - sun * 1.25, 0, 1), frozen = w.law.frozen && sun > 0.15;
    const AMB = 24, tr = (frozen ? 255 - sun * 60 : 255 - night * 150) - AMB, tg = (frozen ? 255 - sun * 22 : 255 - night * 118) - AMB, tb = (frozen ? 255 : 255 - night * 48) - AMB + 6;
    const dusk = sun > 0.02 && sun < 0.4 && !w.law.night ? (0.4 - sun) * 0.5 : 0, wet = w.rain * 0.18;
    P.multiply(tr, tg - dusk * 40 - wet * 30, tb - dusk * 90 - wet * 20);
    if (w.law.blood && w.rain > 0.1) P.multiply(255, 255 - w.rain * 110, 255 - w.rain * 120);
    P.additive(true);
    if (night > 0.2) {
      const gl = night * (w.law.night ? 1 : 0.45) * (0.55 + 0.25 * Math.sin(tm * 1.6));
      for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) { const i = y * N + x; if (w.tree[i]) P.spr('s_treeglow_' + (w.varA[i] % 5), x * TS - ox - 4, y * TS - oy - 12, gl); else if (w.decor[i] === 4 && veg[i] > 0.35) P.rect(x * TS - ox + 7, y * TS - oy + 9, 3, 2, 79, 255, 208, gl); }
    }
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
      const i = y * N + x;
      if (w.fire[i] > 0) { const a = (0.10 + 0.18 * night) * Math.min(1, w.fire[i] * 2); P.rect(x * TS - ox - 10, y * TS - oy - 10, TS + 20, TS + 20, 255, 120, 30, a); P.rect(x * TS - ox - 4, y * TS - oy - 6, TS + 8, TS + 8, 255, 170, 60, a); }
      else if (w.crystal[i] > 1) { const a = clamp(w.crystal[i] / 10, 0.05, 0.4) * (0.6 + 0.4 * Math.sin(tm * 2 + i)) * (0.5 + night * 0.9); P.rect(x * TS - ox - 2, y * TS - oy - 4, TS + 4, TS + 4, 110, 60, 220, a * 0.5); }
    }
    P.additive(false);
    // ---- rain / blood rain / snow
    const cT = temp[clamp(Math.floor(this.cy / TS), 0, N - 1) * N + clamp(Math.floor(this.cx / TS), 0, N - 1)], snowing = cT < 0.5, want = Math.floor(w.rain * (bw * bh) / 700), blood = w.law.blood;
    while (this.drops.length < want) this.drops.push({ x: Math.random() * bw, y: Math.random() * bh, s: 0.7 + Math.random() * 0.6 });
    if (this.drops.length > want) this.drops.length = want;
    for (const d of this.drops) {
      d.y += (snowing ? 18 : 170) * d.s * dt; d.x += (snowing ? Math.sin(tm + d.y * 0.1) * 6 : -30) * dt * d.s; if (d.y > bh) { d.y = -4; d.x = Math.random() * bw; } if (d.x < 0) d.x += bw;
      if (snowing) P.rect(d.x | 0, d.y | 0, 1, 1, 235, 245, 255, 0.9); else if (blood) P.rect(d.x | 0, d.y | 0, 1, 3, 215, 30, 45, 0.8); else P.rect(d.x | 0, d.y | 0, 1, 3, 160, 185, 225, 0.55);
    }
    // ---- selection marker
    if (this.sel) { let sx, sy, ww = TS, hh = TS; if (this.sel.org !== undefined) { const i = this.sel.org; if (!o.alive[i] || o.id[i] !== this.sel.id) { this.sel = null; } else { sx = o.x[i] * TS - ox - 9; sy = o.y[i] * TS - oy - 12; ww = 18; hh = 16; } } else { sx = this.sel.tx * TS - ox; sy = this.sel.ty * TS - oy; }
      if (this.sel) { const q = 0.5 + 0.5 * Math.sin(tm * 6); P.strokeRect(sx | 0, sy | 0, ww, hh, 232, 200, 114, 0.6 + 0.4 * q); } }
    P.end();
  };

  WW.showcase = function (on) {
    const R = WW.game.R, w = WW.game.w; if (!on) { R.show = null; return; }
    let cx = (R.cx / TS) | 0, cy = (R.cy / TS) | 0, best = null, bd = 1e9;                 // nearest wide grassy spot to the camera
    for (let y = 8; y < N - 8; y++) for (let x = 14; x < N - 14; x++) { let ok = true; for (let d = -12; d <= 12 && ok; d += 3) for (let e = -2; e <= 2 && ok; e += 2) if (w.terrain[(y + e) * N + x + d] !== T.GRASS || w.tree[(y + e) * N + x + d]) ok = false; const dd = (x - cx) ** 2 + (y - cy) ** 2; if (ok && dd < bd) { bd = dd; best = [x, y]; } }
    if (!best) best = [cx, cy]; R.scale = 2; R.resize(); R.cx = best[0] * TS; R.cy = (best[1] - 1) * TS; R.clampCam();
    R.show = VARS.map((n, i) => ({ name: n, x: best[0] - 9 + i * 2.6, x0: best[0] - 9.6 + i * 2.6, x1: best[0] - 8.4 + i * 2.6, y: best[1] - 1.5 + (i % 2) * 2.6, dir: i % 2 ? -1 : 1, sp: 0.35, mode: i === 2 || i === 5 ? 'idle' : 'walk' }));
  };
  R.prototype.drawMinimap = function (w, target) {
    const d = new Uint32Array(this.mmData.data.buffer), o = w.o, P = { 0: pack(10, 22, 48), 1: pack(22, 70, 100), 2: pack(150, 135, 90), 3: pack(36, 70, 38), 4: pack(80, 78, 90), 5: pack(30, 90, 130) };
    for (let i = 0; i < NN; i++) {
      let c = P[w.terrain[i]]; if (w.terrain[i] === T.GRASS) { const g = w.veg[i]; c = w.tree[i] ? pack(14, 46, 26) : pack(30 + 30 * (1 - g) | 0, 54 + 56 * g | 0, 30); }
      if (w.snow[i] > 0.3 || (w.isWater[i] && w.temp[i] < -1.5)) c = pack(215, 232, 242); else if (w.burnt[i] > 0.5) c = pack(32, 28, 30);
      if (w.crystal[i] > 1) c = pack(150, 100, 240); if (w.fire[i] > 0) c = pack(255, 150, 40); d[i] = c;
    }
    for (let i = 0; i < o.hw; i++) if (o.alive[i]) d[(o.y[i] | 0) * N + (o.x[i] | 0)] = o.sp[i] === 0 ? pack(230, 200, 140) : o.sp[i] === 1 ? pack(255, 70, 60) : pack(120, 255, 230);
    const g = this.mm.getContext('2d'); g.putImageData(this.mmData, 0, 0);
    const t = target.getContext('2d'); t.imageSmoothingEnabled = false; t.drawImage(this.mm, 0, 0, target.width, target.height);
    const k = target.width / N, vw = this.buf.width / TS * k, vh = this.buf.height / TS * k; t.strokeStyle = '#e8c872'; t.lineWidth = 1; t.strokeRect(((this.cx / TS) * k - vw / 2) + 0.5, ((this.cy / TS) * k - vh / 2) + 0.5, vw, vh);
  };
})(globalThis);
