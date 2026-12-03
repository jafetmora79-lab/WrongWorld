// node tools/laws_test.js - every law and every disaster runs without throwing, and does something measurable
for (const f of ['rng', 'laws', 'worldgen', 'evolve', 'phenotype', 'sim']) require('../src/' + f + '.js');
const WW = globalThis.WW; let bad = 0; const ok = (c, m) => { if (!c) { bad++; console.log('FAIL', m); } };
for (const l of WW.LAWS) { const w = WW.createWorld('WRONG-1'); w.law[l.id] = true; w.lawS[l.id] = 2; try { for (let t = 0; t < 2500; t++) WW.step(w); } catch (e) { ok(false, l.id + ' threw ' + e.message); } console.log(l.id.padEnd(10), 'orgs', WW.totalOrgs(w), 'species', (w.species || []).length, 'flood', Math.max(...w.flood).toFixed(1), 'deaths', JSON.stringify(w.deaths)); }
{ const w = WW.createWorld('WRONG-1'); for (let t = 0; t < 400; t++) WW.step(w); const n0 = WW.totalOrgs(w); WW.disaster(w, 'comet'); WW.step(w); ok(WW.totalOrgs(w) < n0 || w.impact, 'comet'); WW.disaster(w, 'plague'); WW.step(w); ok(w.deaths.plague > 0, 'plague kills'); WW.disaster(w, 'iceage'); for (let t = 0; t < 200; t++) WW.step(w); ok(w.tempBias < -10, 'ice age'); }
{ const w = WW.createWorld('WRONG-1'); w.law.seas = true; for (let t = 0; t < 1500; t++) WW.step(w); ok(Math.max(...w.flood) > 0.9, 'rising seas floods'); }
{ const w = WW.createWorld('WRONG-1'); w.law.bloom = true; for (let t = 0; t < 1000; t++) WW.step(w); let c = 0; for (const v of w.crystal) c += v; ok(c > 5, 'crystal bloom grows crystal'); }
console.log(bad ? bad + ' FAILED' : 'all ok'); process.exit(bad ? 1 : 0);
