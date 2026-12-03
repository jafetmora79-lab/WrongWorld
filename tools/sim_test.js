// Headless ecosystem + law test:  node tools/sim_test.js [seed]
require('../src/rng.js'); require('../src/laws.js'); require('../src/worldgen.js'); require('../src/evolve.js'); require('../src/sim.js');
const WW = globalThis.WW, seed = process.argv[2] || 'WRONG-1';
function run(name, laws, ticks, at = {}, report = 500) {
  const w = WW.createWorld(seed); const t0 = Date.now(); const out = [];
  for (const l of laws) w.law[l] = true;
  for (let t = 1; t <= ticks; t++) {
    if (at[t]) for (const [k, v] of Object.entries(at[t])) w.law[k] = v;
    WW.step(w);
    if (t % report === 0) out.push(`t${t}: H${w.cnt[0]} P${w.cnt[1]} C${w.cnt[2]} veg${(WW.avgVeg(w) * 100) | 0} fire${w.ev.fireTiles} crys${WW.crystalTotal(w) | 0} regrow${w.ev.regrow} reign${w.ev.reignite} gen${w.ev.genesis}`);
  }
  console.log(`== ${name} (${seed}) ${((Date.now() - t0) / ticks).toFixed(2)} ms/tick\n  ` + out.join('\n  ')); return w;
}
const which = process.argv[3] || 'all';
if (which === 'all' || which === 'natural') run('natural', [], 6000, {}, 1000);
if (which === 'all' || which === 'flame') run('fever+spont+birth', ['fever', 'spont', 'birth'], 3000, {}, 250);
if (which === 'all' || which === 'crystal') run('crystal+stone', ['crystal', 'stone'], 4000, {}, 500);
if (which === 'all' || which === 'night') run('night', ['night'], 3000, {}, 500);
if (which === 'all' || which === 'inv') run('night+inverse', ['night', 'inverse'], 3000, {}, 500);
if (which === 'all' || which === 'frozen') run('frozen', ['frozen'], 3000, {}, 500);
if (which === 'all' || which === 'frozeninv') run('frozen+inverse+evolve', ['frozen', 'inverse', 'evolve'], 4000, {}, 500);
if (which === 'nif') run('night+inverse+fever', ['night', 'inverse', 'fever'], 3000, {}, 500);
if (which === 'imm') run('immortal', ['immortal'], 5000, {}, 1000);
if (which === 'hungry') run('hunger', ['hunger'], 3000, {}, 500);
if (which === 'blood') run('blood', ['blood'], 3000, {}, 500);
// discovery check harness: node tools/sim_test.js SEED disc
if (which === 'disc') {
  require('../src/discoveries.js');
  const scen = { flame: [['fever', 'spont', 'birth'], 3000], crystal: [['crystal', 'stone'], 5000], night: [['night'], 2500], nightinv: [['night', 'inverse'], 3000], imm: [['immortal'], 7000], frozen: [['frozen', 'inverse', 'evolve'], 4000], hunger: [['hunger'], 3500], blood: [['blood'], 4000] };
  for (const [n, [laws, ticks]] of Object.entries(scen)) {
    const w = WW.createWorld(seed), known = {}, found = []; for (const l of laws) w.law[l] = true;
    for (let t = 1; t <= ticks; t++) { WW.step(w); if (t % 20 === 0) for (const d of WW.checkDiscoveries(w, known)) { known[d.id] = 1; found.push(d.id + '@' + t); } }
    console.log(n.padEnd(9), found.join(', ') || '-');
  }
}

if (which === 'evo') { const w = run('evolve', ['evolve'], 6000, {}, 1500); console.log(w.species.map(s => `${s.id} ${s.name} ${s.kind} p${s.parent} n${s.count}${s.extinct ? ' EXT' : ''}`).join('\n')); }
