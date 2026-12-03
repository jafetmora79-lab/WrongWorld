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
        let c = document.createElement('canvas'); c.width = im.width; c.height = im.height; let g = c.getContext('2d', { willReadFrequently: true }); g.drawImage(im, 0, 0);
        Art.frames = WW_ATLAS.frames; Art.big = {};
        /* SCALE: the creature art was drawn ~3 tiles wide next to 1.5-tile trees. Shrink every creature frame by CK with a "dominant colour, outline wins" filter (keeps the pixel-art look),
           append the small frames below the atlas and repoint the frame table; the full-size originals stay in the atlas for the UI (Art.big). */
        { const CK = WW.CREATURE_K = 0.3, d0 = g.getImageData(0, 0, c.width, c.height).data, W0 = c.width, jobs = []; let ex = 0, ey = c.height, rowH = 0;
          for (const n of Object.keys(Art.frames)) if (n.startsWith('cr_')) {
            const f = Art.frames[n], nw = Math.max(1, Math.round(f[2] * CK)), nh = Math.max(1, Math.round(f[3] * CK)), im = new ImageData(nw, nh), o = im.data;
            for (let y = 0; y < nh; y++) for (let x = 0; x < nw; x++) {
              const x0 = Math.floor(x / CK), x1 = Math.min(f[2], Math.floor((x + 1) / CK) + 1), y0 = Math.floor(y / CK), y1 = Math.min(f[3], Math.floor((y + 1) / CK) + 1), cnt = new Map(); let a = 0, nn = 0, dn = 0, bd = -1, bdc = 0, bm = -1, bmc = 0;
              for (let yy = y0; yy < y1; yy++) for (let xx = x0; xx < x1; xx++) { nn++; const q = ((f[1] + yy) * W0 + f[0] + xx) * 4; if (d0[q + 3] > 128) { a++; const k = (d0[q] << 16) | (d0[q + 1] << 8) | d0[q + 2], v = (cnt.get(k) || 0) + 1; cnt.set(k, v); if (d0[q] + d0[q + 1] + d0[q + 2] < 150) { dn++; if (v > bdc) { bdc = v; bd = k; } } if (v > bmc) { bmc = v; bm = k; } } }
              if (a * 2 >= nn && a) { const k = dn * 100 >= a * 45 ? bd : bm, i = (y * nw + x) * 4; o[i] = k >> 16; o[i + 1] = (k >> 8) & 255; o[i + 2] = k & 255; o[i + 3] = 255; }
            }
            if (ex + nw > W0) { ex = 0; ey += rowH + 1; rowH = 0; } jobs.push([n, ex, ey, im]); Art.big[n] = f.slice(); ex += nw + 1; rowH = Math.max(rowH, nh);
          }
          const c2 = document.createElement('canvas'); c2.width = W0; c2.height = ey + rowH + 1; const g2 = c2.getContext('2d', { willReadFrequently: true }); g2.drawImage(c, 0, 0);
          for (const [n, x, y, im] of jobs) { g2.putImageData(im, x, y); Art.frames[n] = [x, y, im.width, im.height]; }
          c = c2; g = g2; }
        Art.atlas = c; Art.data = g.getImageData(0, 0, c.width, c.height).data;
        const m = document.createElement('canvas'); m.width = c.width; m.height = c.height; const mg = m.getContext('2d');          // mirrored copy (animals facing left)
        for (const [n, f] of Object.entries(Art.frames)) if (n.startsWith('a_') || n.startsWith('c_') || n.startsWith('cr_') || n.startsWith('p_')) { mg.save(); mg.translate(f[0] + f[2], f[1]); mg.scale(-1, 1); mg.drawImage(c, f[0], f[1], f[2], f[3], 0, 0, f[2], f[3]); mg.restore(); }
        Art.mir = m; Art.ready = true; res();
      }; im.src = WW_ATLAS.png;
    });
  };
  Art.tile = function (name) { const f = Art.frames[name], out = new Uint32Array(f[2] * f[3]), d = Art.data, W = Art.atlas.width; for (let y = 0; y < f[3]; y++) for (let x = 0; x < f[2]; x++) { const o = ((f[1] + y) * W + f[0] + x) * 4; out[y * f[2] + x] = pack(d[o], d[o + 1], d[o + 2], d[o + 3]); } return out; };
  function spr(ctx, name, x, y, alpha, mirror) { const f = Art.frames[name]; if (!f) return; if (alpha !== undefined && alpha < 1) ctx.globalAlpha = alpha; ctx.drawImage(mirror ? Art.mir : Art.atlas, f[0], f[1], f[2], f[3], x | 0, y | 0, f[2], f[3]); if (alpha !== undefined && alpha < 1) ctx.globalAlpha = 1; }
  WW.spr = spr;

  /* ------------------------------------------------------------ static terrain with organic transitions (built once per world) */
  const KEY = ['tb_deep_', 'tb_shallow_', 'tb_sand_', 'tb_grass_', 'tb_rock_'], PRIO = [0, 1, 2, 3, 4];
  const kindOf = t => t === T.DEEP ? 0 : (t === T.SHALLOW || t === T.RIVER) ? 1 : t === T.SAND ? 2 : t === T.GRASS ? 3 : 4;
  const SIDE = ['', '_e', '_s', '_w'];                 // rotated copies of every edge piece (A = the land side)
  const PAIR = { '3,2': 'grass_sand', '2,1': 'sand_shallow', '3,1': 'grass_shallow', '1,0': 'shallow_deep', '4,3': 'rock_grass' };   // 'A,B' -> sheet row: A over B
  /* autotile: cm = [N,E,S,W] neighbour is material A, dm = [NW,NE,SE,SW]. Returns the sprite suffix 'edge|outer|inner' + rotation, or null (then the organic blend is used). */
  const autotile = WW.autotile = function (cm, dm) {
    let nc = 0; for (let k = 0; k < 4; k++) if (cm[k]) nc++;
    if (nc === 1) return ['edge', cm.indexOf(true)];
    if (nc === 2) { if (cm[0] && cm[3]) return ['outer', 0]; if (cm[0] && cm[1]) return ['outer', 1]; if (cm[1] && cm[2]) return ['outer', 2]; if (cm[2] && cm[3]) return ['outer', 3]; return null; }
    if (nc === 0) { let nd = 0; for (let k = 0; k < 4; k++) if (dm[k]) nd++; if (nd === 1) return ['inner', dm.indexOf(true)]; }
    return null;
  };
  WW.buildBase = function (w) {
    const tiles = KEY.map(k => [0, 1, 2, 3].map(v => Art.tile(k + v))), dgrass = [0, 1, 2, 3].map(v => Art.tile('tb_dgrass_' + v)), S = WORLD, cv = document.createElement('canvas'); cv.width = cv.height = S;
    const ec = {}, edgeT = (pair, pc, rot) => { const n = 'te_' + pair + '_' + pc + SIDE[rot]; return ec[n] || (ec[n] = Art.tile(n)); }, cliff = Art.tile('te_grass_cliff_edge');
    const ctx = cv.getContext('2d'), id = ctx.createImageData(S, S), u = new Uint32Array(id.data.buffer), hash2 = WW.hash2, FOAM = pack(120, 190, 205), kinds = new Uint8Array(NN);
    for (let i = 0; i < NN; i++) kinds[i] = kindOf(w.terrain[i]);
    const kAt = (x, y, d) => (x < 0 || y < 0 || x >= N || y >= N) ? d : kinds[y * N + x];
    const NB = [[-1, -1], [0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1], [1, 1]];     // NW N NE W E SW S SE
    for (let ty = 0; ty < N; ty++) for (let tx = 0; tx < N; tx++) {
      const i = ty * N + tx, k0 = kinds[i], v = w.varA[i] & 3, nbk = NB.map(([dx, dy]) => kAt(tx + dx, ty + dy, k0)), own = (k0 === 3 && w.tree[i]) ? dgrass : tiles[k0];
      let any = false; for (let n = 0; n < 8; n++) if (nbk[n] !== k0) { any = true; break; }
      let edgeTile = null;
      if (k0 === 3 && !w.tree[i] && ty < N - 2 && nbk[6] === 3) { const dr = w.h[i] - w.h[i + N], dl = tx > 0 ? w.h[i - 1] - w.h[i - 1 + N] : 0, dq = tx < N - 1 ? w.h[i + 1] - w.h[i + 1 + N] : 0; if (dr > 0.035 && (dl > 0.02 || dq > 0.02)) edgeTile = cliff; }
      if (!edgeTile && any) {                              // the highest-priority different neighbour kind is the 'A' material that intrudes into this tile
        let kk = -1; for (let n = 0; n < 8; n++) if (nbk[n] > k0 && nbk[n] > kk) kk = nbk[n];
        const pair = kk >= 0 && PAIR[kk + ',' + k0];
        if (pair) { const m = n => nbk[n] === kk, at = autotile([m(1), m(4), m(6), m(3)], [m(0), m(2), m(7), m(5)]); if (at) edgeTile = edgeT(pair, at[0], at[1]); }
      }
      for (let py = 0; py < TS; py++) for (let px = 0; px < TS; px++) {
        const wx = tx * TS + px, wy = ty * TS + py; let col = edgeTile ? edgeTile[py * TS + px] : own[v][py * TS + px];
        if (any && !edgeTile) {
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
  R.prototype.newWorld = function (w) { WW.anim.reset(); this.px = null; this.base = WW.buildBase(w); this.parts.length = 0; this.mmFrame = 0; };

  /* painters: the scene is described once (draw) and rendered either by Canvas2D (fallback) or WebGL2 instanced quads (gl.js) */
  function Paint2D(r) { this.r = r; }
  Paint2D.prototype = {
    begin(bw, bh, ox, oy) { const bc = this.bc = this.r.bctx; this.bw = bw; this.bh = bh; bc.imageSmoothingEnabled = false; bc.fillStyle = '#060f26'; bc.fillRect(0, 0, bw, bh); bc.drawImage(this.r.base, ox, oy, bw, bh, 0, 0, bw, bh); },
    spr(name, x, y, a) { spr(this.bc, name, x, y, a); },
    frame(f, x, y, flip, sc, sw) { sc = sc || 1; this.bc.drawImage(flip ? Art.mir : Art.atlas, f[0], f[1], f[2], f[3], x, y, Math.round(f[2] * sc * (sw || 1)), Math.round(f[3] * sc)); },
    frameX(f, x, y, o) { const sc = o.sc || 1, w = Math.round(f[2] * sc * (o.sw || 1)), h = Math.round(f[3] * sc * (o.sh || 1)), bc = this.bc, src = o.flip ? Art.mir : Art.atlas; if (o.al !== undefined && o.al < 1) bc.globalAlpha = o.al;
      if (o.vflip) { bc.save(); bc.translate(x, y + h); bc.scale(1, -1); bc.drawImage(src, f[0], f[1], f[2], f[3], 0, 0, w, h); bc.restore(); } else bc.drawImage(src, f[0], f[1], f[2], f[3], x, y, w, h); if (o.al !== undefined && o.al < 1) bc.globalAlpha = 1; },
    invert(x, y, w, h, a) { const bc = this.bc; bc.globalCompositeOperation = 'difference'; bc.fillStyle = 'rgba(255,255,255,' + a + ')'; bc.fillRect(x, y, w, h); bc.globalCompositeOperation = 'source-over'; },
    rect(x, y, w, h, r, g, b, a) { const bc = this.bc; bc.fillStyle = 'rgba(' + r + ',' + g + ',' + b + ',' + a + ')'; bc.fillRect(x, y, w, h); },
    additive(on) { this.bc.globalCompositeOperation = on ? 'lighter' : 'source-over'; },
    multiply(r, g, b) { const bc = this.bc; bc.globalCompositeOperation = 'multiply'; bc.fillStyle = 'rgb(' + (r | 0) + ',' + (g | 0) + ',' + (b | 0) + ')'; bc.fillRect(0, 0, this.bw, this.bh); },
    strokeRect(x, y, w, h, r, g, b, a) { const bc = this.bc; bc.strokeStyle = 'rgb(' + r + ',' + g + ',' + b + ')'; bc.lineWidth = 1; bc.globalAlpha = a; bc.strokeRect(x + 0.5, y + 0.5, w - 1, h - 1); bc.globalAlpha = 1; },
    end() { const r = this.r, c = r.ctx; c.imageSmoothingEnabled = false; c.clearRect(0, 0, r.canvas.width, r.canvas.height); c.drawImage(r.buf, 0, 0, this.bw * r.scale, this.bh * r.scale); }
  };
  WW.Paint2D = Paint2D;

  R.prototype.draw = function (w, dt) {
    const P = this.painter || (this.painter = new Paint2D(this)), bw = this.buf.width, bh = this.buf.height, tm = this.time += dt, ox = Math.round(this.cx - bw / 2), oy = Math.round(this.cy - bh / 2);
    P.begin(bw, bh, ox, oy); WW.lookBegin(w);
    const x0 = clamp(Math.floor(ox / TS) - 1, 0, N - 1), x1 = clamp(Math.floor((ox + bw) / TS) + 1, 0, N - 1), y0 = clamp(Math.floor(oy / TS) - 2, 0, N - 1), y1 = clamp(Math.floor((oy + bh) / TS) + 2, 0, N - 1);
    this.mutT = w.law.mutate ? Math.min(3, (this.mutT || 0) + dt) : 0; const stoneOn = w.law.stone, crawl = (v, a) => stoneOn ? Math.round(Math.sin(tm * 2.1 + v) * a) : 0;
    const terrain = w.terrain, temp = w.temp, veg = w.veg, varA = w.varA, wf = (tm * 4) | 0;
    // ---- ground pass: living layers painted over the cached base (laws repaint the land: snow, ash, scorch, crystal)
    const FR = Art.frames, prop = (n, px, py, al) => { const f = FR[n]; if (f) P.spr(n, px + 8 - (f[2] >> 1), py + 15 - f[3], al); };
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
      const i = y * N + x, t = terrain[i], px = x * TS - ox, py = y * TS - oy, v = varA[i], vb = v & 1, T1 = temp[i];
      if (t === T.DEEP || t === T.SHALLOW || t === T.RIVER) { let shore = false; for (let dy = -1; dy <= 1 && !shore; dy++) for (let dx = -1; dx <= 1; dx++) { const xx = x + dx, yy = y + dy; if (xx < 0 || yy < 0 || xx >= N || yy >= N) continue; const tt = terrain[yy * N + xx]; if (tt !== T.DEEP && tt !== T.SHALLOW && tt !== T.RIVER) { shore = true; break; } } if (shore) { if (T1 < -1) P.spr('tb_ice_' + vb, px, py, clamp((-T1 - 1) / 3, 0, 0.9)); continue; } }
      if (t === T.DEEP || t === T.SHALLOW) { P.spr('tb_' + (t === T.DEEP ? 'deep_' : 'shallow_') + (((wf >> 1) + v) & 3), px, py, 0.4); if (t === T.SHALLOW && v % 29 === 3 && T1 >= -1) P.spr('pr_lily', px - 1, py, 1); if (T1 < -1) P.spr('tb_ice_' + vb, px, py, clamp((-T1 - 1) / 3, 0, 0.9)); continue; }
      if (t === T.RIVER) { P.spr('tb_river_' + (((wf >> 1) + v) & 3), px, py, 0.85); if (T1 < -1) P.spr('tb_ice_' + vb, px, py, clamp((-T1 - 1) / 3, 0, 0.9)); continue; }
      const cr = w.crystal[i]; if (cr > 0.15 && t !== T.ROCK) P.spr('tb_crystal_' + vb, px, py, Math.min(0.95, cr / 2.2));
      const fl = w.flood[i]; if (fl > 0.04 && t !== T.ROCK) { P.spr('tb_shallow_' + (((wf >> 1) + v) & 3), px, py, Math.min(0.9, fl * 0.95)); }
      const b = w.burnt[i]; if (b > 0.04) P.spr('tb_ash_' + vb, px, py, Math.min(1, b * 1.2)); if (w.fire[i] > 0) P.spr('tb_scorch_' + vb, px, py, Math.min(1, w.fire[i] * 2));
      if (t === T.GRASS || t === T.SAND) { const dc = w.decor[i]; if (dc >= 4 && veg[i] > 0.35 && b < 0.2 && !w.tree[i]) prop(dc === 4 ? 'pr_mushroom' : 'pr_bush_berry', px, py); }
      const sn = w.snow[i];
      if (sn > 0.08) {
        let nm = null;
        if (sn > 0.5 && t !== T.ROCK) { const lo = j => j < 0 || j >= NN || w.snow[j] < 0.25, nx = x < N - 1, pxn = x > 0, ny = y < N - 1, py_ = y > 0, c = k => k;
          nm = WW.autotile([py_ && lo(i - N), nx && lo(i + 1), ny && lo(i + N), pxn && lo(i - 1)], [py_ && pxn && lo(i - N - 1), py_ && nx && lo(i - N + 1), ny && nx && lo(i + N + 1), ny && pxn && lo(i + N - 1)]); }
        P.spr(nm ? 'te_grass_snow_' + nm[0] + SIDE[nm[1]] : 'tb_snow_' + vb, px, py, Math.min(1, sn * 2));
      } else if (T1 < 2 && t !== T.ROCK) P.spr('tb_snow_' + vb, px, py, clamp((2 - T1) / 5, 0, 0.9) * 0.3);
    }
    // ---- organisms bucketed by tile row
    const night0 = clamp(1 - w.sun * 1.25, 0, 1), o = w.o, A0 = WW.anim.update(this, w, tm, dt), rows = this.rowLists || (this.rowLists = []); for (let r = 0; r < N; r++) { if (rows[r]) rows[r].length = 0; else rows[r] = []; }
    for (let i = 0; i < o.hw; i++) if (o.alive[i]) { const ty = o.y[i] | 0; if (ty >= y0 && ty <= y1) rows[ty].push(i); }
    // ---- tall pass (row by row: later rows overlap earlier ones)
    const fl = Art.frames;
    for (let y = y0; y <= y1; y++) {
      for (let x = x0; x <= x1; x++) {
        const i = y * N + x, t = terrain[i], px = x * TS - ox, py = y * TS - oy, v = varA[i];
        if (t === T.ROCK && v % 5 < 2) prop(temp[i] < 3 ? 'pr_mountsnow_' + (v & 3) : 'pr_mount_' + (v & 3), px, py + 4);
        if (w.tree[i]) { if (v % 5 < 3) prop(w.snow[i] > 0.25 ? 'pr_pine_snow' : (temp[i] > 13 && v % 3 !== 0) ? 'pr_oak' : 'pr_pine', px, py + 2); }
        else if (w.charTree[i]) prop('pr_tree_burnt', px, py + 2);
        else if (t === T.GRASS && !w.decor[i]) { const M1 = stoneOn ? 5 : 37, M2 = stoneOn ? 11 : 61, M3 = stoneOn ? 19 : 97, hop = stoneOn ? -((Math.abs(Math.sin(tm * 5 + v)) * 3) | 0) : 0; if (stoneOn && v % M1 === 4) { P.additive(true); P.rect(px + 4 + crawl(v, 5), py + 14, 8, 2, 190, 170, 130, 0.35 + 0.2 * Math.sin(tm * 5 + v)); P.additive(false); }
 if (v % M1 === 4) prop('pr_rock_s', px + crawl(v, 5), py + hop + crawl(v + 2, 2)); else if (v % M2 === 7) prop('pr_rock_m', px + crawl(v, 5), py + hop + crawl(v + 2, 2)); else if (v % M3 === 9) prop('pr_rock_l', px + crawl(v, 4), py + (hop >> 1) + crawl(v + 2, 1)); }
        else if (t === T.SAND && v % 19 === 5 && temp[i] > 12) prop('pr_cactus', px, py);
        const c = w.crystal[i]; if (c > 0.4) prop(c < 2.5 ? 'pr_crystal_s' : c < 6 ? 'pr_crystal_m' : 'pr_crystal_l', px, py);
        const bk = w.bld && w.bld[i];
        if (bk) {                                                            // builder structures (rare heritable trait): pop up when first seen, weather away at the end
          const bs = this.bldSeen || (this.bldSeen = new Map()); let t0 = bs.get(i); if (t0 === undefined) { t0 = tm; bs.set(i, t0); if (bs.size > 1 || this.bldReady) for (let q = 0; q < 6; q++) WW.fx.add({ x: x * TS + 8, y: y * TS + 13, vx: (q - 2.5) * 7, vy: -9 - (q & 1) * 4, life: 0.5, t: 0, col: [175, 160, 125], s: 2 }); }
          const al = Math.min(1, (tm - t0) * 2.5) * (w.bldL[i] !== undefined && w.bldL[i] < 300 ? w.bldL[i] / 300 : 1), rise = Math.max(0, 1 - (tm - t0) * 3) * 4;
          if (bk === 1) { prop('pr_rock_s', px - 3, py + 2 + rise, al); prop('pr_rock_s', px + 3, py + 3 + rise, al); prop('pr_rock_s', px, py - 1 + rise, al); }
          else if (bk === 2) { prop('pr_rock_s', px - 4, py + 3 + rise, al); prop('pr_rock_s', px + 4, py + 3 + rise, al); prop('pr_rock_s', px, py + 2 + rise, al); prop('pr_rock_s', px - 2, py - 1 + rise, al); }
          else if (bk === 3) { prop('pr_nest', px, py - 6 + rise, al); }
          else prop('pr_crystal_m', px, py + rise, al);
        } else if (this.bldSeen && this.bldSeen.size) this.bldSeen.delete(i);
        const bn = w.bones[i]; if (bn > 0.1) prop(bn > 0.8 ? 'pr_carcass' : 'pr_bones', px, py, Math.min(1, bn * 4));
        if (!w.fire[i] && w.burnt[i] > 0.9 && t !== T.ROCK) prop('pr_embers', px, py, Math.min(1, (w.burnt[i] - 0.9) * 10));
        if (w.fire[i] > 0) { prop('pr_fire_' + ((((tm * 9) | 0) + v) % 4), px, py, 1); if (Math.random() < 0.08 && this.parts.length < 400) this.parts.push({ x: x * TS + 4 + Math.random() * 8, y: y * TS + 2, vx: (Math.random() - 0.5) * 8, vy: -(10 + Math.random() * 16), life: 0.8 + Math.random() * 0.8, t: 0 }); }
      }
      for (const i of (this.show ? [] : rows[y])) {
        if (!this.px) { this.px = new Float32Array(o.x.length); this.py = new Float32Array(o.x.length); this.mv = new Float32Array(o.x.length); }
        if (o.gen[i] > 0 && o.age[i] < WW.EGG_T) {                                    // egg stage: a nest and an egg that wobbles, then hatches
          const ex = Math.round(o.x[i] * TS - ox), ey = Math.round(o.y[i] * TS - oy), fn = FR.pr_nest, fe = FR.pr_egg, left = WW.EGG_T - o.age[i], wob = left < 50 ? Math.round(Math.sin(tm * (left < 20 ? 40 : 18) + i) * (left < 20 ? 2 : 1)) : 0;
          if (fn && fe) { const nw = Math.round(fn[2] * 0.6), nh = Math.round(fn[3] * 0.6), ew = Math.round(fe[2] * 0.6), eh = Math.round(fe[3] * 0.6); P.frameX(fn, ex - (nw >> 1), ey - nh + 2, { sc: 0.6 }); P.frameX(fe, ex - (ew >> 1) + wob, ey - nh - eh + 4, { sc: 0.6 }); if (left < 8) { P.additive(true); P.rect(ex - 3, ey - 9, 6, 6, 255, 245, 200, 0.5 * (1 - left / 8)); P.additive(false); } }
          continue;
        }
        if (WW.anim.hides(o.id[i])) continue;
        const look = WW.orgLook(w, o, i);
        if (this.px[i] && (Math.abs(o.x[i] - this.px[i]) + Math.abs(o.y[i] - this.py[i])) > 0.0004) this.mv[i] = tm; this.px[i] = o.x[i]; this.py[i] = o.y[i];
        const pose = WW.anim.pose(this, w, i, tm), flipB = Math.cos(o.ang[i]) < 0, flip = pose.flipOv ? !flipB : flipB, nm = pose.anim, fr = ((tm * pose.rate + i * 0.37) | 0) % (nm === 'walk' ? 4 : 2), f = fl[look.frame + '_' + nm + '_' + fr]; if (!f) continue;
        let sc = look.scale, sw = pose.sw, odd = 0;
        if (w.law.hunger && o.sp[i] === 0) sw *= 0.8;                                  // ENDLESS HUNGER: thin, gaunt grazers
        if (w.law.mutate) { const hh = ((o.id[i] * 2654435761) >>> 0) % 100; if (hh < 12) { odd = hh < 6 ? 1 : 2; const k = Math.min(1, this.mutT / 1.5); if (odd === 1) { sc *= 1 + 0.6 * k; sw *= 1 + 0.5 * k; } else { sc *= 1 + 0.4 * k; sw *= 1 - 0.45 * k; } } }   // RAPID MUTATION: visibly odd individuals
        const sh = pose.sh, fw = Math.round(f[2] * sc * sw), fh = Math.round(f[3] * sc * sh), sx = Math.round(o.x[i] * TS - ox - fw / 2) + pose.dx, sy = Math.round(o.y[i] * TS - oy - fh + 3) + pose.dy;
        P.rect(sx + (fw >> 2), sy + fh - 2, fw >> 1, 2, 0, 0, 0, 0.28);
        P.frameX(f, sx, sy, { flip, sc, sw, sh });
        { const st = WW.anim.st; if (st) { st.lastF[i] = look.frame + '_' + nm + '_' + fr; st.lastFlip[i] = flip ? 1 : 0; st.lastSc[i] = sc; st.vis[i] = 1; } }
        if (pose.flash || pose.tint) { P.additive(true); P.frameX(f, sx, sy, { flip, sc, sw, sh, al: pose.flash ? 1 : 0.6 }); P.additive(false); }
        if (odd) { const q = 0.5 + 0.5 * Math.sin(tm * 9 + i); P.additive(true); P.rect(sx - 1, sy - 1, fw + 2, 1, 255, 80, 240, 0.5 * q); P.rect(sx - 1, sy + fh, fw + 2, 1, 120, 255, 120, 0.5 * q); P.rect(sx - 1, sy, 1, fh, 255, 80, 240, 0.4 * q); P.rect(sx + fw, sy, 1, fh, 120, 255, 120, 0.4 * q); P.additive(false); }
        if (w.law.evolve || w.law.mutate) {                                          // DNA shimmer: a wave of light rolls over the herds
          const per = 380, ph = (tm * 110) % per, d = ((sx + ox + (sy + oy) * 0.6 - ph) % per + per) % per;
          if (d < 100) { const a = Math.sin(d / 100 * Math.PI); P.additive(true); const c1 = w.law.mutate && !w.law.evolve ? [255, 90, 240] : [90, 255, 225], c2 = w.law.mutate && !w.law.evolve ? [150, 255, 120] : [255, 225, 110]; P.frameX(f, sx, sy, { flip, sc, sw, sh }); if (a > 0.5) P.frameX(f, sx, sy, { flip, sc, sw, sh }); for (let q = 0; q < 2; q++) { const yy = sy - 3 - ((tm * 18 + q * 7) % 12), xx = sx + (fw >> 1) + Math.round(Math.sin(tm * 8 + q * 3.1 + i) * 4) * (q ? 1 : -1); P.rect(xx, yy | 0, 2, 2, (q ? c2 : c1)[0], (q ? c2 : c1)[1], (q ? c2 : c1)[2], 0.9 * a); } P.additive(false); }
        }
        { const em = pose.emote || (w.law.hunger && o.sp[i] === 0 && o.en[i] < 7.2 ? 'ui_emote_alert' : null), ef = em && FR[em]; if (ef) { const ew = Math.round(ef[2] * 0.7), eh = Math.round(ef[3] * 0.7); P.frameX(ef, sx + (fw >> 1) - (ew >> 1), sy - eh + 2 - Math.round(Math.abs(Math.sin(tm * 6 + i)) * 2), { sc: 0.7 }); } }
      }
    }
    WW.anim.drawAfter(P, this, w, ox, oy, tm, dt);
    // ---- showcase: all eight creatures parading, to inspect the art live (WW.showcase(true))
    if (this.show) for (const c of this.show) {
      if (!c.t0) c.t0 = tm; c.x += c.dir * c.sp * dt; if (c.x > c.x1) c.dir = -1; else if (c.x < c.x0) c.dir = 1; const k = ((tm * 10) | 0) % 6, id = ((tm * 2.2) | 0) % 4;
      const anim = c.mode === 'idle' ? 'idle' : 'walk', f = fl['cr_' + c.name + '_' + anim + '_' + (anim === 'walk' ? ((tm * 8) | 0) % 4 : ((tm * 1.6) | 0) % 2)]; if (!f) continue;
      const sx = Math.round(c.x * TS - ox - f[2] / 2), sy = Math.round(c.y * TS - oy - f[3] + 3);
      P.rect(sx + (f[2] >> 2), sy + f[3] - 4, f[2] >> 1, 3, 0, 0, 0, 0.28); P.frame(f, sx, sy, c.dir < 0);
    }
    // ---- embers
    P.additive(true);
    for (let k = this.parts.length - 1; k >= 0; k--) { const p = this.parts[k]; p.t += dt; if (p.t > p.life) { this.parts.splice(k, 1); continue; } p.x += p.vx * dt; p.y += p.vy * dt; const a = 1 - p.t / p.life; if (a > 0.5) P.rect(Math.round(p.x - ox), Math.round(p.y - oy), 1, 1, 255, 190, 70, a); else P.rect(Math.round(p.x - ox), Math.round(p.y - oy), 1, 1, 220, 70, 20, Math.min(1, a * 1.4)); }
    P.additive(false);
    // ---- lighting: day/night tint (multiply), then luminous things (additive)
    const sun = w.sun, night = clamp(1 - sun * 1.25, 0, 1), frozen = w.law.frozen && sun > 0.15;
    const AMB = 24, tr = (frozen ? 255 - sun * 60 : 255 - night * 95) - AMB, tg = (frozen ? 255 - sun * 22 : 255 - night * 70) - AMB, tb = (frozen ? 255 : 255 - night * 28) - AMB + 6;
    const dusk = sun > 0.02 && sun < 0.4 && !w.law.night ? (0.4 - sun) * 0.5 : 0, wet = w.rain * 0.18;
    P.multiply(tr, tg - dusk * 40 - wet * 30, tb - dusk * 90 - wet * 20);
    if (w.law.blood && w.rain > 0.1) P.multiply(255, 255 - w.rain * 110, 255 - w.rain * 120);
    P.additive(true);
    if (night > 0.2) {
      const gl = night * (w.law.night ? 1 : 0.45) * (0.55 + 0.25 * Math.sin(tm * 1.6));
      for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) { const i = y * N + x; if (w.tree[i] && w.varA[i] % 5 < 3 && w.snow[i] < 0.25) { const gf = FR[(temp[i] > 13 && w.varA[i] % 3 !== 0) ? 'pr_oak_glow' : 'pr_pine_glow']; if (gf) P.spr((temp[i] > 13 && w.varA[i] % 3 !== 0) ? 'pr_oak_glow' : 'pr_pine_glow', x * TS - ox + 8 - (gf[2] >> 1), y * TS - oy + 17 - gf[3], gl * 0.45); } else if (!w.tree[i] && w.decor[i] === 4 && veg[i] > 0.35) P.rect(x * TS - ox + 7, y * TS - oy + 9, 3, 2, 79, 255, 208, gl); }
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
    if (WW.fx) WW.fx.draw(P, this, w, ox, oy, bw, bh, tm, dt);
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
    const forms = Object.keys(Art.frames).filter(k => /^cr_.+_idle_0$/.test(k) && !k.includes('__')).map(k => k.slice(3, -7)); R.scale = 1; R.resize(); R.show = forms.map((n, i) => ({ name: n, x: best[0] - 11 + (i % 8) * 3.1, x0: best[0] - 11.5 + (i % 8) * 3.1, x1: best[0] - 10.5 + (i % 8) * 3.1, y: best[1] - 4.5 + ((i / 8) | 0) * 3.2, dir: i % 2 ? -1 : 1, sp: 0.3, mode: i % 5 === 2 ? 'idle' : 'walk' }));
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
