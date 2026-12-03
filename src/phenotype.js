/* phenotype.js - genome -> look. A species' look is a list of PART sprites (a base body plus marks), decided once per species and cached,
 * so drawing a creature costs nothing extra. Part sprites live in assets/sprites (c_* bodies, p_* marks); swap the PNGs and the look follows.
 * Pure functions (no DOM) so tools/pheno_test.js can run them in node. */
(function (G) {
  const WW = G.WW = G.WW || {};
  const PLAN = ['grazer', 'stalker', 'crystal'];
  // where each mark sits on each body, as fractions of the frame (x from the left, y from the top; mirrored when the animal faces left)
  const ANCHOR = {
    grazer: { p_crest: [0.62, 0.22], p_stripe: [0.26, 0.40], p_spot: [0.30, 0.54] },
    stalker: { p_crest: [0.58, 0.14], p_stripe: [0.24, 0.30], p_spot: [0.32, 0.46] },
    crystal: { p_crest: [0.40, 0.10], p_stripe: [0.30, 0.30], p_spot: [0.30, 0.44] }
  };
  function body(sp, g, night) {
    if (sp === 0) return night ? 'glow' : g.opt < 8 ? 'fluff' : g.opt > 20 ? 'ash' : 'green';
    if (sp === 1) return g.size >= 1.25 ? 'wyvern' : 'fox';
    return 'crystal';
  }
  /* s: a species record ({sp, found:{set,opt,tol,spd,size}}); night: bool. Returns {key, plan, body, marks[], desc[]} */
  WW.phenotype = function (s, night) {
    const f = s.found && s.found.set ? s.found : { opt: 14, tol: 13, spd: 1, size: 1 }, plan = PLAN[s.sp] || 'grazer', b = body(s.sp, f, !!night), marks = [], desc = [];
    if (f.size >= 1.18) { marks.push('p_crest'); desc.push('crested'); }
    if (f.spd >= 1.12) { marks.push('p_stripe'); desc.push('striped'); }
    if (f.tol >= 19) { marks.push('p_spot'); desc.push('glow-spotted'); }
    if (b === 'fluff') desc.push('furred'); else if (b === 'ash') desc.push('armoured'); else if (b === 'glow') desc.push('night-lit'); else if (b === 'wyvern') desc.push('winged');
    return { key: plan + ':' + b + ':' + marks.join('+'), plan, body: b, marks, desc };
  };
  WW.markAnchor = (plan, mark) => (ANCHOR[plan] || ANCHOR.grazer)[mark];
  /* cached per species id; the cache entry is rebuilt when the species' founding traits settle or day turns to night */
  const cache = new Map();
  WW.lookOf = function (w, lin) {
    const s = w.species && w.species[lin]; if (!s) return null;
    const night = w.law && w.law.night ? 1 : 0, ck = (s.found && s.found.set ? 1 : 0) + ':' + night; let e = cache.get(lin);
    if (!e || e.ck !== ck || e.name !== s.name) { e = { ck, name: s.name, look: WW.phenotype(s, night) }; cache.set(lin, e); }
    return e.look;
  };
  WW.lookReset = () => cache.clear();
})(typeof globalThis !== 'undefined' ? globalThis : window);
