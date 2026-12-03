/* phenotype.js - the creature composer. genome (+ the laws a lineage evolved under) -> a LOOK: which whole-body form from the reference sheets,
 * which palette-swap variant, and a size step.  Everything is explainable: each rule names the law or trait that caused it (look.why).
 * Pure functions (no DOM) so tools/pheno_test.js can run them in node.  Sprites: cr_<form>[__<variant>]_<idle|walk>_<k> in the atlas. */
(function (G) {
  const WW = G.WW = G.WW || {};
  const has = (env, k) => env.indexOf(k) >= 0, LN = id => (WW.LAW_BY_ID && WW.LAW_BY_ID[id] ? WW.LAW_BY_ID[id].name : id).toLowerCase();
  const ANCESTOR = ['b_blob', 'b_blob__rose', 'b_blob__violet'];
  const scaleOf = s => s < 1.15 ? 1 : s < 1.35 ? 1.25 : s < 1.6 ? 1.5 : 2;
  const SIZE_WORD = ['', 'large', 'huge', 'giant'];
  function pick(sp, g, env) {                // -> [form, why]
    const hot = g.opt > 20, cold = g.opt < 8 || has(env, 'frozen'), small = g.size < 1.0 && g.spd < 0.9;
    if (has(env, 'stone') && sp !== 1) return [g.size >= 1.3 ? 'gl_mammoth' : 'gl_golem', 'a stone diet (' + LN('stone') + ')'];
    if (sp === 0) {
      if (has(env, 'inverse')) return ['w_plant', LN('inverse')];
      if (has(env, 'night')) return [small ? 'c_glowbeetle' : 'g_glow', LN('night')];
      if (has(env, 'blood')) return ['g_red', LN('blood')];
      if (has(env, 'hunger')) return ['g_bone', LN('hunger')];
      if (has(env, 'immortal')) return ['g_flower', LN('immortal')];
      if (has(env, 'crystal')) return [small ? 'c_snail' : 'g_crystal', LN('crystal')];
      if (g.size >= 1.5) return ['t_turtle', 'great size'];
      if (cold) return ['g_sand__snow', has(env, 'frozen') ? LN('frozen') : 'a cold range'];
      if (hot) return [small ? 'c_beetle' : 'g_sand', 'a hot range'];
      if (g.tol >= 18) return ['g_golem', 'a thick hide'];
      if (g.spd >= 1.15) return ['g_bone', 'a lean, fast build'];
      return [small ? 'c_beetle' : 'g_moss', 'lush grazing'];
    }
    if (sp === 1) {
      if (g.size >= (has(env, 'lowgrav') ? 1.2 : 1.35)) return [hot || has(env, 'spont') || has(env, 'fever') ? 'f_phoenix' : 'f_firebird', 'great size and speed (wings)'];
      if (has(env, 'frozen') && g.spd >= 1.2) return ['sw_ice', LN('frozen')];
      if (has(env, 'night')) return ['s_night', LN('night')];
      if (has(env, 'blood')) return ['s_blood', LN('blood')];
      if (has(env, 'hunger')) return ['s_ribbed', LN('hunger')];
      if (has(env, 'crystal')) return ['s_crystal', LN('crystal')];
      if (has(env, 'spont') || has(env, 'fever') || hot) return ['s_lava', has(env, 'spont') ? LN('spont') : has(env, 'fever') ? LN('fever') : 'a hot range'];
      if (cold) return ['s_snow', has(env, 'frozen') ? LN('frozen') : 'a cold range'];
      if (g.tol >= 18) return ['s_thorn', 'a tough, spined hide'];
      if (g.spd >= 1.15 || g.opt > 16) return ['s_desert', g.spd >= 1.15 ? 'a fast build' : 'a warm range'];
      return ['s_thorn', 'open hunting'];
    }
    return ['c_snail', LN('crystal')];
  }
  /* sp: 0 grazer lineage, 1 stalker, 2 crystal; g: {opt,tol,spd,size}; env: active law ids; ancestor: still the one-eyed blob */
  WW.compose = function (sp, g, env, ancestor) {
    env = env || [];
    if (ancestor) return { key: 'blob' + sp, form: 'b_blob', variant: sp === 0 ? '' : sp === 1 ? 'rose' : 'violet', frame: 'cr_' + ANCESTOR[sp], scale: 1, plan: 'blob', why: 'ancestor', desc: ['ancestral form'] };
    const [f, why] = pick(sp, g, env), [form, variant] = f.split('__'), sc = scaleOf(g.size), key = f + '@' + sc;
    return { key, form, variant: variant || '', frame: 'cr_' + f, scale: sc, plan: form.split('_')[0], why, desc: [SIZE_WORD[[1, 1.25, 1.5, 2].indexOf(sc)], why].filter(Boolean) };
  };
  const dist = (a, b) => Math.abs(a.opt - b.opt) / 6 + Math.abs(a.tol - b.tol) / 8 + Math.abs(a.spd - b.spd) / 0.3 + Math.abs(a.size - b.size) / 0.35;
  const ENV0 = [];
  /* species card look: from the species' founding centroid and the laws it was born under */
  WW.speciesLook = function (s) { const f = s.found && s.found.set ? s.found : { opt: 14, tol: 13, spd: 1, size: 1 }; return WW.compose(s.sp, f, s.env || ENV0, s.parent < 0); };
  /* per-organism look (stages: a young population stays blob, then drifts into the form its genome and laws explain); cached by quantised genome */
  const cache = new Map(); let frameN = -1, roots = [null, null, null], lawKey = '';
  WW.lookBegin = function (w) {
    const act = WW.LAWS ? WW.LAWS.filter(l => w.law[l.id]).map(l => l.id) : [], k = act.join(','); if (k !== lawKey) { lawKey = k; cache.clear(); WW.activeLaws = act; }
    for (let sp = 0; sp < 3; sp++) { const r = w.species && w.species.find(s => s.parent < 0 && s.sp === sp); roots[sp] = r && r.found && r.found.set ? r.found : null; }
  };
  WW.orgLook = function (w, o, i) {
    const sp = o.sp[i], r = roots[sp], g = { opt: o.opt[i], tol: o.tol[i], spd: o.spd[i], size: o.size[i] }, S = w.species && w.species[o.lin[i]], root = !S || S.parent < 0;
    const ancestor = root && (o.gen[i] < 3 || !r || dist(g, r) < 0.35);
    const k = sp + ':' + (ancestor ? 'A' : Math.round(g.opt / 2) + ',' + Math.round(g.tol / 3) + ',' + Math.round(g.spd * 10) + ',' + Math.round(g.size * 8) + ',' + (root ? '' : S.id)); let e = cache.get(k);
    if (!e) { e = WW.compose(sp, g, root ? WW.activeLaws || ENV0 : S.env || ENV0, ancestor); cache.set(k, e); } return e;
  };
  WW.lookReset = () => { cache.clear(); lawKey = ''; };
  WW.animCounts = { idle: 2, walk: 4 };
})(typeof globalThis !== 'undefined' ? globalThis : window);
