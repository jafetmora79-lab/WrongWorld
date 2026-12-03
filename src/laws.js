/* laws.js - the twelve laws. Each law only flips a flag; every effect lives in sim.js and acts through shared properties
 * (temperature, moisture, fertility, vegetation, fire, crystal, energy...). Nothing here knows about any other law. */
(function (G) {
  const WW = G.WW = G.WW || {};
  WW.LAWS = [
    { id: 'night', name: 'ETERNAL NIGHT', start: true, desc: 'Sunlight disappears. Photosynthesis starves and the world turns cold.' },
    { id: 'inverse', name: 'INVERSE PHOTOSYNTHESIS', start: false, desc: 'Vegetation grows in darkness instead of sunlight.' },
    { id: 'birth', name: 'BURNING BIRTH', start: true, desc: 'Burned terrain produces new vegetation once the fire subsides.' },
    { id: 'fever', name: 'FEVER FOREST', start: true, desc: 'Trees raise the temperature around them.' },
    { id: 'spont', name: 'SPONTANEOUS COMBUSTION', start: true, desc: 'Terrain above the ignition temperature catches fire.' },
    { id: 'crystal', name: 'CRYSTAL DEATH', start: false, desc: 'The dead leave crystalline deposits in the soil.' },
    { id: 'stone', name: 'LIVING STONE', start: false, desc: 'Enough crystal in one place gives rise to new organisms.' },
    { id: 'hunger', name: 'ENDLESS HUNGER', start: true, desc: 'Every living thing burns resources at twice the rate.' },
    { id: 'immortal', name: 'IMMORTALITY', start: true, desc: 'Nothing dies of old age. Everything else still can.' },
    { id: 'evolve', name: 'ACCELERATED EVOLUTION', start: false, desc: 'Organisms adapt to their environment far more often.' },
    { id: 'blood', name: 'BLOOD RAIN', start: false, desc: 'Rain falls red, enriching soil and driving strange growth.' },
    { id: 'frozen', name: 'FROZEN SUN', start: false, desc: 'Sunlight lowers local temperature instead of raising it.' },
    { id: 'mutate', name: 'RAPID MUTATION', start: false, desc: 'Every birth is a gamble. Offspring stray far from their parents.' },
    { id: 'longnight', name: 'LONG NIGHT', start: false, desc: 'Days grow short and nights long, season after season.' },
    { id: 'seas', name: 'RISING SEAS', start: false, desc: 'The water creeps inland, drowning the low ground and forcing life uphill.' },
    { id: 'bloom', name: 'CRYSTAL BLOOM', start: false, desc: 'Crystal seeps up through mineral-rich soil without anything having to die.' },
    { id: 'plague', name: 'PREDATOR PLAGUE', start: false, desc: 'A sickness stalks the hunters. Prey breathe easy, until the hunters are gone.' },
    { id: 'lowgrav', name: 'GRAVITY HALVED', start: false, desc: 'Everything is lighter and faster. Great, fast hunters can take to the air.' }
  ];
  WW.LAW_FAVOURS = { night: 'glow, big eyes, night-sight', frozen: 'thick fur, cold tolerance', fever: 'heat tolerance, pale hides', inverse: 'plant-like walkers', birth: 'fast breeders', spont: 'heat tolerance, fire-proof', crystal: 'crystal diets, shells', stone: 'stone bodies, size', hunger: 'lean speed, ribbed build', immortal: 'long life, flowers', evolve: 'faster adaptation', blood: 'red hunters', mutate: 'wild variation', lowgrav: 'wings, great size', seas: 'high-ground herds, swimmers', longnight: 'glow, night-sight', bloom: 'crystal feeders', plague: 'resistance, scattered herds' };
  WW.LAW_COST = { night: 2, inverse: 3, birth: 1, fever: 2, spont: 2, crystal: 2, stone: 3, hunger: 2, immortal: 3, evolve: 4, blood: 3, frozen: 3, mutate: 3, longnight: 2, seas: 3, bloom: 3, plague: 2, lowgrav: 3 };   // Influence per minute at strength 1
  WW.LAW_ICON = { night: 'ui_law_night', inverse: 'ui_law_inverse', birth: 'ui_law_birth', fever: 'ui_law_fever', spont: 'ui_law_spont', crystal: 'ui_law_crystal', stone: 'ui_law_stone', hunger: 'ui_law_hunger', immortal: 'ui_law_immortal', evolve: 'ui_law_evolve', blood: 'ui_law_blood', frozen: 'ui_law_frozen', mutate: 'ui_law_evolve', longnight: 'ui_law_night', seas: 'ui_w_rain', bloom: 'ui_law_crystal', plague: 'ui_law_hunger', lowgrav: 'ui_star' };
  WW.LAW_BY_ID = {}; WW.LAWS.forEach(l => WW.LAW_BY_ID[l.id] = l);
})(globalThis);
