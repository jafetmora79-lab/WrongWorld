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
    { id: 'frozen', name: 'FROZEN SUN', start: false, desc: 'Sunlight lowers local temperature instead of raising it.' }
  ];
  WW.LAW_BY_ID = {}; WW.LAWS.forEach(l => WW.LAW_BY_ID[l.id] = l);
})(globalThis);
