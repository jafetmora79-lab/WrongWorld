// node tools/run_test.js - a run plays through 4 eras headless, deterministic per seed, with a random-law bot
for (const f of ['rng', 'laws', 'worldgen', 'evolve', 'phenotype', 'sim', 'requests', 'run']) require('../src/' + f + '.js');
const WW = globalThis.WW; let bad = 0; const ok = (c, m) => { if (!c) { bad++; console.log('FAIL', m); } };
function play(seed, botSeed) {
  const w = WW.createWorld(seed), run = new WW.Run(seed, { tutorial: false }), R = WW.mulberry(botSeed), log = [];
  const hooks = { setLaw: (id, on) => { w.law[id] = on; w.lawS[id] = run.strength[id] || 1; }, event: t => WW.disaster(w, t) };
  const ids = Object.keys(run.unlocked);
  for (let t = 0; t < 16000 && !run.finished; t++) {
    WW.step(w);
    if (t % 300 === 0) { const open = Object.keys(run.unlocked); const id = open[(R() * open.length) | 0]; if (w.law[id]) { if (!run.forced || run.forced !== id) hooks.setLaw(id, false); } else if (!run.canEnable(w, id)) hooks.setLaw(id, true); }
    for (const e of run.update(w, hooks)) log.push(e.type + (e.kind ? ':' + e.kind : ''));
    if (t % 60 === 0) for (const q of run.requests) if (!q.done) { const m = WW.matches(w, q.def)[0]; if (m) { const c = run.claim(w, q, m, hooks); if (c) log.push('claim:' + q.id); } }
  }
  return { log, res: run.result(w), fin: run.finished, eras: run.era, infl: run.influence };
}
const a = play('WRONG-1', 7), b = play('WRONG-1', 7);
ok(a.fin, 'run finishes'); ok(a.eras === 3, 'reaches era 4'); ok(JSON.stringify(a) === JSON.stringify(b), 'deterministic');
ok(a.log.filter(x => x.startsWith('disaster')).length === 4, '4 disasters'); ok(a.log.includes('end'), 'end event');
console.log(a.log.join(' '), JSON.stringify(a.res));
console.log(bad ? bad + ' FAILED' : 'all ok'); process.exit(bad ? 1 : 0);
