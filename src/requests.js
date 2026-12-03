/* requests.js - specimen requests: predicates over a living species and its composed look. You cannot design the answer; you create the conditions evolution needs.
 * tier 1 = reachable with one or two laws, tier 3 = needs a chain. tools/balance_bot.js prunes any request no law combination can reach. */
(function (G) {
  const WW = G.WW = G.WW || {};
  const F = (...n) => l => n.indexOf(l.form) >= 0;
  const R = (id, tier, shape, text, hint, test) => ({ id, tier, shape, text, hint, test, hold: [0, 500, 800, 1100][tier] });   // hold = ticks the species must keep matching before it can be claimed
  const E = (s, ...ids) => ids.every(i => s.env.indexOf(i) >= 0);
  /* test(s, look, w): s = species record (living, >= 6 individuals), look = WW.speciesLook(s) */
  WW.REQUESTS = [
    R('furgraze', 1, 'circle', 'A grazer with a thick white winter coat', 'Cold ranges grow fur: tilt the climate colder.', (s, l) => l.form === 'g_sand' && l.variant === 'snow'),
    R('sandgraze', 1, 'square', 'A sand-coloured grazer of the hot lands', 'Heat-adapted grazers lose the fur.', (s, l) => l.form === 'g_sand' && !l.variant),
    R('nightgraze', 1, 'triangle', 'A grazer that glows in the dark', 'Long darkness grows light.', (s, l) => F('g_glow', 'c_glowbeetle')(l)),
    R('beetle', 1, 'diamond', 'A small slow beetle', 'Small and slow grazers curl into shells.', (s, l) => F('c_beetle', 'c_glowbeetle')(l)),
    R('bigone', 1, 'hex', 'A giant of any kind', 'Size grows where food is plentiful.', (s, l) => s.found.set && s.found.size >= 1.45),
    R('hotlover', 1, 'square', 'A creature that thrives in heat', 'Raise the temperature and wait.', (s, l) => s.found.set && s.found.opt >= 24 && E(s, 'fever')),
    R('coldlover', 1, 'circle', 'A creature that thrives in the cold', 'Freeze the world and let them adapt.', (s, l) => s.found.set && s.found.opt <= 5 && E(s, 'frozen')),
    R('speedy', 1, 'triangle', 'A speed demon (very fast)', 'Hunger and predators breed speed.', (s, l) => s.found.set && s.found.spd >= 1.35),
    R('tough', 1, 'diamond', 'A hardy creature that tolerates extremes', 'Harsh swings in temperature breed toughness.', (s, l) => s.found.set && s.found.tol >= 17.5),
    R('thornhunt', 2, 'hex', 'A spined hunter with a tough hide', 'Tough predators grow thorns.', (s, l) => l.form === 's_thorn'),
    R('snowhunt', 2, 'circle', 'A white hunter of the cold', 'Cold predators turn white.', (s, l) => l.form === 's_snow'),
    R('deserthunt', 2, 'square', 'A sand-coloured hunter of the warm lands', 'Fast or warm-range stalkers look like desert foxes.', (s, l) => l.form === 's_desert'),
    R('lavahunt', 2, 'triangle', 'A hunter with glowing lava cracks', 'Fire and heat mark stalkers.', (s, l) => l.form === 's_lava'),
    R('nighthunt', 2, 'diamond', 'A hunter of the night', 'Eternal night makes dark hunters.', (s, l) => l.form === 's_night'),
    R('ribhunt', 2, 'hex', 'A starved, ribby hunter with a second jaw', 'Endless hunger strips the flesh.', (s, l) => l.form === 's_ribbed'),
    R('bloodbeast', 2, 'circle', 'A blood-red beast', 'Blood rain stains everything it feeds.', (s, l) => F('g_red', 's_blood')(l)),
    R('boneling', 2, 'square', 'A bone-thin grazer', 'Endless hunger again, on the gentle ones.', (s, l) => l.form === 'g_bone' && E(s, 'hunger')),
    R('flowergraze', 2, 'triangle', 'A grazer in bloom', 'When nothing dies, bark and flowers grow.', (s, l) => l.form === 'g_flower'),
    R('crystalgraze', 2, 'diamond', 'A grazer with a crystal back', 'Crystal soil grows into living backs.', (s, l) => F('g_crystal', 'c_snail')(l)),
    R('crystalhunt', 2, 'hex', 'A crystal-spined stalker', 'Hunters that feed on crystal-fed prey.', (s, l) => l.form === 's_crystal'),
    R('turtle', 2, 'circle', 'A great island turtle', 'Great size in a grazing line.', (s, l) => l.form === 't_turtle'),
    R('stonekin', 3, 'square', 'A living stone: a golem', 'Crystal, stone and time.', (s, l) => l.plan === 'gl'),
    R('mammoth', 3, 'triangle', 'A mossy mammoth', 'A giant that eats stone.', (s, l) => l.form === 'gl_mammoth'),
    R('walkplant', 3, 'diamond', 'A walking plant', 'Make the green grow in the dark.', (s, l) => l.form === 'w_plant'),
    R('flyhunt', 3, 'hex', 'A flying predator', 'Great, fast hunters take to the air.', (s, l) => s.sp === 1 && l.plan === 'f'),
    R('phoenix', 3, 'circle', 'A fire-winged predator', 'A flyer born of a hot world.', (s, l) => l.form === 'f_phoenix'),
    R('icerider', 3, 'square', 'A swimmer of the frozen sea', 'Fast hunters under a frozen sun.', (s, l) => l.form === 'sw_ice'),
    R('furglow', 2, 'diamond', 'A glowing grazer of the cold', 'Cold and dark together: fur and light.', (s, l) => F('g_glow', 'c_glowbeetle')(l) && s.found.opt <= 9),
    R('fastgiant', 2, 'hex', 'A giant that is also fast', 'Plenty of food and predators to outrun.', (s, l) => s.found.size >= 1.4 && s.found.spd >= 1.2),
    R('tinyfast', 2, 'triangle', 'A tiny darting thing', 'Small bodies and a hungry world.', (s, l) => s.found.set && s.found.size <= 0.85 && s.found.spd >= 1.2),
    R('anyclimate', 2, 'circle', 'A creature at ease in any climate', 'Swing the temperature hard, back and forth.', (s, l) => s.found.set && s.found.tol >= 17 && s.found.opt >= 12 && s.found.opt <= 20),
    R('darkflyer', 3, 'square', 'A flyer of the long night', 'Great hunters, with the sun taken away.', (s, l) => l.plan === 'f' && E(s, 'night')),
    R('crystaleater', 3, 'diamond', 'A crystal-eating predator', 'Hunters raised on crystal-fed prey.', (s, l) => s.sp === 1 && E(s, 'crystal') && l.form === 's_crystal'),
    R('stoneeater', 3, 'triangle', 'Something that eats crystal', 'Let stone creatures rise from crystal.', (s, l) => s.sp === 2),
    R('family', 3, 'diamond', 'Four grazer species alive at once', 'Let drift and isolation split the herd.', (s, l, w) => s.sp === 0 && w.species.filter(x => x.sp === 0 && !x.extinct && x.count >= 6 && x.parent >= 0).length >= 4),
    R('deep', 3, 'hex', 'A lineage three branches deep', 'Let species give rise to species.', (s, l, w) => { let d = 0, p = s; while (p && p.parent >= 0 && d < 9) { p = w.species[p.parent]; d++; } return d >= 4; })
  ];
  /* signature bounties: only offered in their own world type (sandbox), never in the Challenge pool */
  const SIG = (world, r) => { r.world = world; WW.REQUESTS.push(r); };
  SIG('archipelago', R('isleborn', 2, 'hex', 'A species born cut off on its own island', 'Water is a wall. Let separate islands drift apart.', (s, l) => s.iso > 0));
  SIG('highlands', R('bothends', 2, 'hex', 'A mountain species and a valley species, side by side', 'Altitude is climate. Let the peaks and the lowlands each adapt.', (s, l, w) => s.sp === 0 && s.iso === 3 && w.species.some(x => x !== s && !x.extinct && x.sp === 0 && x.iso === 1 && x.count >= 6)));
  SIG('frostland', R('furherd', 2, 'hex', 'A frost-born species: a white-furred grazer that branched from the ancestors', 'The cold favours fur. Let a new herd split off and turn white.', (s, l, w) => s.sp === 0 && s.parent >= 0 && l.variant === 'snow'));
  SIG('badlands', R('scorchhunter', 2, 'hex', 'A hardened hunter of the scorched lands', 'Hunters raised on burnt ground grow thorns and armour.', (s, l) => l.form === 's_thorn' || l.form === 's_desert'));
  WW.REQ_BY_ID = {}; WW.REQUESTS.forEach(r => WW.REQ_BY_ID[r.id] = r);
  /* the species that currently satisfy a request (alive, evolved past the ancestor, at least 6 strong) */
  WW.matches = function (w, req) {
    const out = []; if (!w.species) return out;
    for (const s of w.species) { if (s.extinct || s.count < 6 || !s.found || !s.found.set) continue; const l = WW.speciesLook(s); if (l.plan === 'blob') continue; let ok = false; try { ok = req.test(s, l, w); } catch (e) { } if (ok) out.push(s); }
    return out;
  };
})(typeof globalThis !== 'undefined' ? globalThis : window);
