/* discoveries.js - detects interesting world states from the simulation's own numbers (nothing is scripted).
 * Each entry reads shared properties / counters; `unlocks` opens further laws. Checked every 20 ticks. */
(function (G) {
  const WW = G.WW = G.WW || {};
  const lt = (w, id) => (w.lawTicks && w.lawTicks[id]) || 0;
  WW.DISCOVERIES = [
    { id: 'wildfire', name: 'WILDFIRE', desc: 'A hundred tiles burn at once. The land remembers fire.', hint: 'Let fire run wild.', unlocks: ['crystal'], check: w => w.ev.fireTiles >= 120 },
    { id: 'eternal_flame', name: 'ETERNAL FLAME', desc: 'Forest ignites, ash gives birth to forest, and the forest ignites again. The fire never ends.', hint: 'Heat, ignition and rebirth in a loop.', unlocks: ['frozen'], check: w => w.law.birth && (w.law.fever || w.law.spont) && lt(w, 'birth') >= 600 && w.ev.reignite >= 150 && w.ev.fireTiles > 0 },
    { id: 'long_dark', name: 'THE LONG DARK', desc: 'The sun has been gone long enough that the green is dying away.', hint: 'Take the sun away and wait.', unlocks: ['inverse'], check: w => lt(w, 'night') >= 400 && WW.avgVeg(w) < w.startVeg * 0.3 },
    { id: 'extinction', name: 'EXTINCTION', desc: 'Nothing moves. The world is quiet and empty.', hint: 'End all life.', unlocks: ['evolve'], check: w => w.tick > 300 && WW.totalOrgs(w) === 0 },
    { id: 'crystal_graveyard', name: 'CRYSTAL GRAVEYARD', desc: 'The soil glitters with the remains of the dead.', hint: 'Let the dead leave something behind.', unlocks: ['stone'], check: w => w.law.crystal && WW.crystalTotal(w) >= 60 },
    { id: 'crystal_genesis', name: 'CRYSTAL GENESIS', desc: 'Living things have risen out of the crystal itself.', hint: 'Give the crystal a reason to move.', unlocks: ['blood'], check: w => w.ev.genesis >= 8 },
    { id: 'mineral_ecosystem', name: 'MINERAL ECOSYSTEM', desc: 'Stone creatures die into the crystal that gives birth to more stone creatures. A closed loop with no flesh in it.', hint: 'A cycle of crystal, birth and death.', unlocks: [], check: w => w.law.crystal && w.law.stone && lt(w, 'stone') >= 600 && w.cnt[2] >= 25 && w.ev.genesis >= 40 },
    { id: 'life_without_light', name: 'LIFE WITHOUT LIGHT', desc: 'Green things persist in permanent darkness. They have learned to grow without the sun.', hint: 'Plants that grow in the dark.', unlocks: ['blood'], check: w => lt(w, 'night') >= 800 && lt(w, 'inverse') >= 800 && WW.avgVeg(w) >= 0.10 },
    { id: 'endless_generation', name: 'THE ENDLESS GENERATION', desc: 'The old never die and the young keep coming. The world fills with the ancient.', hint: 'Never let anything die of age.', unlocks: [], check: w => lt(w, 'immortal') >= 1200 && WW.totalOrgs(w) >= 400 && w.ancients >= 10 },
    { id: 'frozen_paradise', name: 'FROZEN PARADISE', desc: 'Under a sun that only chills, an ecosystem thrives in the cold.', hint: 'Life under a cold sun.', unlocks: [], check: w => lt(w, 'frozen') >= 600 && w.cnt[0] + w.cnt[1] >= 80 && WW.avgVeg(w) >= 0.10 },
    { id: 'hunger_spiral', name: 'HUNGER SPIRAL', desc: 'Everything eats twice as much. The hunters starved first, or the whole population fell with them.', hint: 'Appetite without limit.', unlocks: [], check: w => w.law.hunger && lt(w, 'hunger') >= 400 && ((w.track.peakPred >= 10 && w.cnt[1] === 0) || (w.track.peakHunger >= 150 && WW.totalOrgs(w) < w.track.peakHunger * 0.35)) },
    { id: 'red_bloom', name: 'RED BLOOM', desc: 'Crimson rain has fed the soil until everything overflows with growth.', hint: 'Feed the soil with something other than water.', unlocks: [], check: w => lt(w, 'blood') >= 500 && WW.avgVeg(w) >= 0.7 }
  ];
  WW.DISC_BY_ID = {}; WW.DISCOVERIES.forEach(d => WW.DISC_BY_ID[d.id] = d);
  /* returns the discoveries made on this check; `known` = { id: true } of what the player already has */
  WW.checkDiscoveries = function (w, known) {
    w.lawTicks = w.lawTicks || {}; for (const l of WW.LAWS) w.lawTicks[l.id] = w.law[l.id] ? (w.lawTicks[l.id] || 0) + 20 : 0;
    const tot = WW.totalOrgs(w); w.track.peakHunger = w.law.hunger ? Math.max(w.track.peakHunger || 0, tot) : 0; w.track.peakPred = w.law.hunger ? Math.max(w.track.peakPred || 0, w.cnt[1]) : 0;
    let anc = 0; if (w.law.immortal) { const o = w.o; for (let i = 0; i < o.hw; i++) if (o.alive[i] && o.age[i] > 2900) anc++; } w.ancients = anc;
    const out = []; for (const d of WW.DISCOVERIES) { if (known[d.id]) continue; let ok = false; try { ok = d.check(w); } catch (e) { } if (ok) out.push(d); } return out;
  };
})(globalThis);
