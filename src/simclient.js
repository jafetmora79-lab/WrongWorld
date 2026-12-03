/* simclient.js - main-thread side of the simulation Worker. Keeps the game's world object (G.w) up to date from snapshots.
 * Falls back to stepping in the page (mode 'local') when a Worker can't be created (file:// in some browsers, or ?noworker=1). */
(function (G) {
  const WW = G.WW = G.WW || {};
  const S = WW.sim = { mode: 'local', worker: null, epoch: 0, tps: 0, stepMs: 0, snaps: 0, getW: null, onDisc: null, onSpecies: null };
  S.init = function (getW, onDisc) {
    S.getW = getW; S.onDisc = onDisc;
    if (/noworker=1/.test(location.search) || typeof Worker === 'undefined') return;
    try { S.worker = new Worker('src/simworker.js?v=dec9'); } catch (e) { S.worker = null; return; }
    S.mode = 'worker'; S.worker.onerror = e => { console.warn('sim worker failed, falling back to the page', e.message); S.mode = 'local'; S.worker = null; };
    S.worker.onmessage = e => {
      const m = e.data; if (m.epoch !== S.epoch) return; const w = S.getW(); if (!w) return;
      if (m.t === 'disc') { if (S.onDisc) S.onDisc(m); return; }
      S.snaps++; S.tps = m.tps; S.stepMs = m.stepMs;
      w.tick = m.tick; w.sun = m.sun; w.rain = m.rain; w.rainTarget = m.rainTarget; w.stormLeft = m.stormLeft; w.rainTimer = m.rainTimer; w.cnt = m.cnt; w.deaths = m.deaths; w.ev = m.ev; w.histN = m.histN; w.species = m.species; w.bio = m.bio; if (m.spEv && m.spEv.length && S.onSpecies) S.onSpecies(m.spEv); w.immAt = m.immAt;
      Object.assign(w.law, m.law);
      for (const k in m.hist) w.hist[k] = m.hist[k];
      const o = w.o; for (const k in m.org) o[k].set(m.org[k]); o.hw = m.hw; o.nextId = m.nextId;
      if (m.tiles) for (const k in m.tiles) w[k].set(m.tiles[k]);
    };
  };
  S.newWorld = function (seed, found) { S.epoch++; if (S.worker) S.worker.postMessage({ t: 'new', epoch: S.epoch, seed, found: found || {} }); };
  S.setLaw = (id, v) => { if (S.worker) S.worker.postMessage({ t: 'law', id, v }); };
  S.setLawS = (id, v) => { if (S.worker) S.worker.postMessage({ t: 'lawS', id, v }); };
  S.event = (type, arg) => { if (S.worker) S.worker.postMessage({ t: 'event', type, arg }); else if (S.getW()) WW.disaster(S.getW(), type, arg); };
  S.follow = id => { if (S.worker) S.worker.postMessage({ t: 'follow', id }); else if (S.getW()) WW.follow(S.getW(), id); };
  S.reseed = () => { if (S.worker) S.worker.postMessage({ t: 'reseed' }); else if (S.getW()) return WW.reseed(S.getW()); };
  S.setSpeed = v => { if (S.worker) S.worker.postMessage({ t: 'speed', v }); };
  S.setPaused = v => { if (S.worker) S.worker.postMessage({ t: 'pause', v }); };
  S.markFound = f => { if (S.worker) S.worker.postMessage({ t: 'found', found: f }); };
})(typeof globalThis !== 'undefined' ? globalThis : window);
