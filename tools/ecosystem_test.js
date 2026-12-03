// node tools/ecosystem_test.js [ticks] - with NO laws on, grazers and stalkers must coexist for 10 min game time (12000 ticks at 20 TPS) on every world type.
// Headless (no rendering), uncapped tick rate, one worker thread per job across all cores; 3 seeds x 5 world types.
const { Worker, isMainThread, parentPort, workerData } = require('worker_threads'), os = require('os');
const TICKS = +process.argv[2] || 12000, SEEDS = (process.env.SEEDS || 'WRONG-1,EMBER-212,ALPHA-7').split(',');
if (!isMainThread) {
  for (const f of ['rng', 'laws', 'worldgen', 'evolve', 'phenotype', 'sim', 'requests']) require('../src/' + f + '.js'); const WW = globalThis.WW, { type, nm, ticks } = workerData;
  const w = WW.createWorld(nm + (type === 'temperate' ? '' : '|' + type)); let zero = 0, minH = 1e9, minP = 1e9, maxP = 0, dieP = -1, dieH = -1, sumP = 0, n = 0;
  for (let t = 0; t < ticks; t++) { WW.step(w); if (t > 2000 && t % 100 === 0) { minH = Math.min(minH, w.cnt[0]); minP = Math.min(minP, w.cnt[1]); maxP = Math.max(maxP, w.cnt[1]); sumP += w.cnt[1]; n++; } if (w.cnt[1] === 0) { zero++; if (zero > 300 && dieP < 0) dieP = t; } else zero = 0; if (w.cnt[0] === 0) { dieH = t; break; } }
  parentPort.postMessage({ type, nm, minH, minP, maxP, avgP: (sumP / Math.max(1, n)) | 0, dieP, dieH, ok: dieP < 0 && dieH < 0 && minP >= 1 && minH >= 5 });
} else {
  const WW = (() => { require('../src/rng.js'); require('../src/laws.js'); require('../src/worldgen.js'); return globalThis.WW; })();
  const jobs = []; for (const type of Object.keys(WW.WORLD_TYPES)) for (const nm of SEEDS) jobs.push({ type, nm, ticks: TICKS }); const res = []; let next = 0, running = 0; const t0 = Date.now();
  const pump = () => { while (running < os.cpus().length && next < jobs.length) { const wk = new Worker(__filename, { workerData: jobs[next++] }); running++; wk.on('message', m => res.push(m)); wk.on('error', e => { console.error(e); process.exit(2); }); wk.on('exit', () => { running--; if (next < jobs.length) pump(); else if (!running) done(); }); } };
  const done = () => { let bad = 0; res.sort((a, b) => a.type.localeCompare(b.type) || a.nm.localeCompare(b.nm)); for (const r of res) { if (!r.ok) bad++; console.log(r.ok ? 'ok  ' : 'FAIL', r.type.padEnd(12), r.nm.padEnd(10), 'herb min', r.minH, 'pred min/avg/max', r.minP, r.avgP, r.maxP, r.dieP >= 0 ? 'preds died@' + r.dieP : '', r.dieH >= 0 ? 'herb died@' + r.dieH : ''); } console.log((bad ? bad + ' FAILED' : 'all ok') + ' (' + ((Date.now() - t0) / 1000).toFixed(1) + 's, ' + os.cpus().length + ' threads)'); process.exit(bad ? 1 : 0); };
  pump();
}
