// node tools/pheno_test.js  - genome -> look is deterministic; branching species get distinct looks; every part sprite named exists in the atlas.
for (const f of ['rng', 'laws', 'worldgen', 'evolve', 'phenotype', 'sim']) require('../src/' + f + '.js');
const WW = globalThis.WW, frames = JSON.parse(require('fs').readFileSync(__dirname + '/../assets/atlas.json', 'utf8'));
let bad = 0; const ok = (c, m) => { if (!c) { bad++; console.log('FAIL', m); } };
const mk = (sp, o) => ({ sp, found: Object.assign({ set: true, opt: 14, tol: 13, spd: 1, size: 1 }, o) });
ok(WW.phenotype(mk(0), false).key === 'grazer:green:', 'plain grazer');
ok(WW.phenotype(mk(0, { opt: 4 }), false).body === 'fluff', 'cold grazer is furred');
ok(WW.phenotype(mk(0, { opt: 24 }), false).body === 'ash', 'hot grazer is armoured');
ok(WW.phenotype(mk(0), true).body === 'glow', 'night grazer glows');
ok(WW.phenotype(mk(1, { size: 1.4 }), false).body === 'wyvern', 'big stalker is winged');
const big = WW.phenotype(mk(0, { size: 1.3, spd: 1.2, tol: 22 }), false); ok(big.marks.length === 3 && big.desc.includes('crested'), 'three marks');
ok(WW.phenotype(mk(0), false).key === WW.phenotype(mk(0), false).key, 'deterministic');
for (const p of [mk(0), mk(1, { size: 1.4 }), mk(2), big]) { const l = WW.phenotype(p, false); for (const n of [`c_${l.body}_idle_0`, `c_${l.body}_walk_5`, ...l.marks]) ok(frames[n], 'atlas has ' + n); for (const m of l.marks) ok(WW.markAnchor(l.plan, m), 'anchor ' + m); }
// a real run: with Accelerated Evolution, branches appear and at least one differs visibly from its parent
const w = WW.createWorld('WRONG-1'); w.law.evolve = true; let br = 0, differ = 0;
for (let t = 1; t <= 6000; t++) { WW.step(w); const e = w.speciesEvents; if (e && e.length) { for (const x of e) if (x.type === 'branch') { br++; if (WW.phenotype(x.s, false).key !== WW.phenotype(x.parent, false).key) differ++; } e.length = 0; } }
console.log('branches', br, 'visibly different from parent', differ, 'species', w.species.length);
ok(br >= 3, 'branching happens'); ok(differ >= 1, 'a branch looks different from its parent');
console.log(bad ? bad + ' FAILED' : 'all ok'); process.exit(bad ? 1 : 0);
