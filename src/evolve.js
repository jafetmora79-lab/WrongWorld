/* evolve.js - species registry, drift detection, branching into new species with generated Latin-style names. */
(function (G) {
  const WW = G.WW = G.WW || {};
  const GEN = ['Vel', 'Mor', 'Thal', 'Cor', 'Ner', 'Lum', 'Pyr', 'Gla', 'Umb', 'Sel', 'Kra', 'Dra', 'Ost', 'Fen', 'Ari', 'Zen'];
  const GEN2 = ['ax', 'ora', 'ium', 'ensis', 'odon', 'aris', 'ella', 'us', 'ia', 'ys'];
  const EPI = ['gracilis', 'magnus', 'minor', 'velox', 'lentus', 'glacialis', 'ignis', 'nocturnus', 'umbrosus', 'crystallinus', 'aquaticus', 'robustus', 'pallidus', 'ferox', 'mirabilis'];
  const KIND = ['herbivore', 'predator', 'crystal'];
  function name(w, parent) {
    const r = w.rnd;
    if (parent && r() < 0.6) { const g = parent.name.split(' ')[0]; return g + ' ' + EPI[(r() * EPI.length) | 0]; }
    return GEN[(r() * GEN.length) | 0] + GEN2[(r() * GEN2.length) | 0] + ' ' + EPI[(r() * EPI.length) | 0];
  }
  function reg(w, sp, parent, tr) {
    w.species = w.species || [];
    const s = { id: w.species.length, sp, kind: KIND[sp], parent: parent ? parent.id : -1, name: name(w, parent), born: w.tick, found: tr, env: w.law ? Object.keys(w.law).filter(k => w.law[k]) : [], count: 0, peak: 0, extinct: false, extinctAt: -1 };
    { const r = w.rnd, d = [r() * 2 - 1, r() * 2 - 1, r() * 2 - 1, r() * 2 - 1], L = Math.hypot(d[0], d[1], d[2], d[3]) || 1; s.drift = d.map(v => v / L); }
    for (let tries = 0; tries < 20 && w.species.some(x => x.name === s.name); tries++) s.name = name(w, parent);
    w.species.push(s); return s;
  }
  WW.founderLineage = function (w, sp) {
    w.founders = w.founders || [];
    if (!w.founders[sp]) w.founders[sp] = reg(w, sp, null, { opt: 0, tol: 0, spd: 1, size: 1, set: false });
    return w.founders[sp].id;
  };
  const dist = (a, b) => Math.abs(a.opt - b.opt) / 6 + Math.abs(a.tol - b.tol) / 8 + Math.abs(a.spd - b.spd) / 0.3 + Math.abs(a.size - b.size) / 0.35;
  /* call every ~40 ticks: updates counts, sets founder centroids, branches drifted lineages, marks extinctions */
  WW.speciesUpdate = function (w) {
    const o = w.o, S = w.species; if (!S) return [];
    const n = S.length, cnt = new Array(n).fill(0), m = S.map(() => ({ opt: 0, tol: 0, spd: 0, size: 0 }));
    for (let i = 0; i < o.hw; i++) if (o.alive[i]) { const l = o.lin[i]; cnt[l]++; const a = m[l]; a.opt += o.opt[i]; a.tol += o.tol[i]; a.spd += o.spd[i]; a.size += o.size[i]; }
    const events = [];
    for (let l = 0; l < n; l++) {
      const s = S[l]; s.count = cnt[l]; s.peak = Math.max(s.peak, cnt[l]);
      if (!cnt[l]) { if (!s.extinct && s.born < w.tick - 40) { s.extinct = true; s.extinctAt = w.tick; events.push({ type: 'extinct', s }); } continue; }
      const a = m[l]; for (const k in a) a[k] /= cnt[l];
      if (!s.found.set) { s.found = Object.assign({ set: true }, a); continue; }
      // a branch is rare: a big, long-lived lineage whose average traits drifted far enough that the NEW species would look different
      const thr = 1.1 + 0.1 * n; let go = cnt[l] >= 12 && w.tick - (s.lastBr || s.born) >= 1100 && dist(a, s.found) > thr;
      const env = w.law ? Object.keys(w.law).filter(k => w.law[k]) : [];
      if (go && WW.compose) { const nf = Object.assign({ set: true }, a), pk = WW.speciesLook(s), ck = WW.compose(s.sp, nf, env, false); go = pk.key !== ck.key || pk.variant !== ck.variant; }
      let isoIsl = 0, ga = null, gsel = null;                                 // ARCHIPELAGO: a population cut off on its own island can branch by itself (allopatric speciation)
      if (!go && w.isl && w.nIsl > 1 && cnt[l] >= 10 && w.tick - (s.lastBr || s.born) >= 1500) {
        const gm = {}; for (let i = 0; i < o.hw; i++) if (o.alive[i] && o.lin[i] === l) { const id = w.isl[(o.y[i] | 0) * 128 + (o.x[i] | 0)] || 0; if (!id) continue; const g = gm[id] || (gm[id] = { n: 0, opt: 0, tol: 0, spd: 0, size: 0 }); g.n++; g.opt += o.opt[i]; g.tol += o.tol[i]; g.spd += o.spd[i]; g.size += o.size[i]; }
        for (const id in gm) { const g = gm[id]; if (g.n < 8 || g.n > cnt[l] * 0.85) continue; for (const k of ['opt', 'tol', 'spd', 'size']) g[k] /= g.n; if (dist(g, s.found) > 0.9 + 0.1 * n) { const nf = Object.assign({ set: true }, g); let ok = true; if (WW.compose) { const pk = WW.speciesLook(s), ck = WW.compose(s.sp, nf, env, false); ok = pk.key !== ck.key || pk.variant !== ck.variant; } if (ok) { isoIsl = +id; ga = g; go = true; break; } } }
        if (go) gsel = i => (w.isl[(o.y[i] | 0) * 128 + (o.x[i] | 0)] || 0) === isoIsl;
      }
      if (go) {
        s.lastBr = w.tick; const c = reg(w, s.sp, s, Object.assign({ set: true }, ga || a)); c.lastBr = w.tick; if (isoIsl) c.iso = isoIsl; events.push({ type: 'branch', s: c, parent: s });
        const cz = env.filter(k => k !== 'evolve' && WW.LAW_BY_ID[k]).map(k => WW.LAW_BY_ID[k].name); c.cause = cz.length ? cz.slice(0, 2).join(' + ') : 'natural drift';
        for (let i = 0; i < o.hw; i++) if (o.alive[i] && o.lin[i] === l) {
          const t = { opt: o.opt[i], tol: o.tol[i], spd: o.spd[i], size: o.size[i] };
          if (gsel ? gsel(i) : dist(t, c.found) < dist(t, s.found)) o.lin[i] = c.id;
        }
      }
    }
    return events;
  };
})(typeof globalThis !== 'undefined' ? globalThis : window);
