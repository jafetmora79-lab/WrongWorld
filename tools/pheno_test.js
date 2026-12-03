// node tools/pheno_test.js - the composer: deterministic, explainable, every named sprite exists in the atlas, and real runs produce visibly different branches.
for (const f of ['rng', 'laws', 'worldgen', 'evolve', 'phenotype', 'sim']) require('../src/' + f + '.js');
const WW = globalThis.WW, frames = JSON.parse(require('fs').readFileSync(__dirname + '/../assets/atlas.json', 'utf8'));
let bad = 0; const ok = (c, m) => { if (!c) { bad++; console.log('FAIL', m); } };
const g = o => Object.assign({ opt: 14, tol: 13, spd: 1, size: 1 }, o), C = (sp, o, env, anc) => WW.compose(sp, g(o), env || [], anc);
ok(C(0, {}, [], true).frame === 'cr_b_blob', 'grazer ancestor is the blob'); ok(C(1, {}, [], true).variant === 'rose' && C(2, {}, [], true).variant === 'violet', 'ancestor variants');
ok(C(0, { opt: 4 }).form === 'g_sand' && C(0, { opt: 4 }).variant === 'snow', 'cold grazer: white fur'); ok(C(0, { opt: 24 }).form === 'g_sand', 'hot grazer: sand');
ok(C(0, {}, ['night']).form === 'g_glow', 'night: glow'); ok(C(1, {}, ['blood']).form === 's_blood', 'blood: red stalker'); ok(C(1, {}, ['crystal']).form === 's_crystal', 'crystal stalker');
ok(C(1, { size: 1.5 }).plan === 'f', 'big stalker flies'); ok(C(0, {}, ['stone']).form === 'gl_golem', 'stone diet: golem'); ok(C(0, {}, ['inverse']).form === 'w_plant', 'inverse photosynthesis: walker-plant');
ok(C(0, { size: 1.2 }).scale === 1.25 && C(0, { size: 1.7 }).scale === 2, 'size steps'); ok(C(0, {}, ['night']).why.includes('night'), 'look is explained by the law');
ok(C(0, { opt: 4 }).key === C(0, { opt: 4 }).key, 'deterministic');
const fx = { 0: 0, 1: 1, 2: 2 }; let n = 0;
for (const sp of [0, 1, 2]) for (const env of [[], ['night'], ['blood'], ['hunger'], ['immortal'], ['crystal'], ['stone'], ['inverse'], ['frozen'], ['spont']]) for (const o of [{}, { opt: 4 }, { opt: 24 }, { size: 1.5 }, { size: 1.8 }, { spd: 0.8, size: 0.9 }, { spd: 1.3 }]) {
  const l = C(sp, o, env); n++; for (const nm of [l.frame + '_idle_0', l.frame + '_idle_1', l.frame + '_walk_0', l.frame + '_walk_3']) ok(frames[nm], 'atlas has ' + nm);
}
const w = WW.createWorld('WRONG-1'); w.law.evolve = true; w.law.fever = true; let br = 0, differ = 0;
for (let t = 1; t <= 12000; t++) { WW.step(w); const e = w.speciesEvents; if (e && e.length) { for (const x of e) if (x.type === 'branch') { br++; if (WW.speciesLook(x.s).key !== WW.speciesLook(x.parent).key) differ++; } e.length = 0; } }
console.log('combos', n, 'branches', br, 'visibly different from parent', differ, 'species', w.species.length);
ok(br >= 3 && br <= 30, 'branching is rare but happens'); ok(differ === br, 'a branch looks different from its parent');
console.log(bad ? bad + ' FAILED' : 'all ok'); process.exit(bad ? 1 : 0);
