/* ui.js - the run layer's interface: title menu, run HUD, specimen requests, law slots and dials, era banner, results, Bestiary, settings.
 * Game rules live in run.js; this file only shows them and forwards the player's clicks. */
(function (G) {
  const WW = G.WW = G.WW || {}, $ = id => document.getElementById(id), U = WW.ui = {}; let api = null, G0 = null, run = null, hudT = 0, reqT = 0, matchCache = {}, lowWarned = false, nameSeen = {}, mode = 'sandbox';
  const SHAPES = { circle: 'border-radius:50%', square: '', triangle: 'clip-path:polygon(50% 0,100% 100%,0 100%)', diamond: 'clip-path:polygon(50% 0,100% 50%,50% 100%,0 50%)', hex: 'clip-path:polygon(25% 0,75% 0,100% 50%,75% 100%,25% 100%,0 50%)' };
  const pad = n => String(n).padStart(2, '0'), fmt = t => { const s = Math.floor(t / 20); return Math.floor(s / 60) + ':' + pad(s % 60); };
  const esc = s => String(s).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
  U.run = () => run; U.mode = () => mode;
  U.init = a => {
    api = a; G0 = a.G; const S = a.save; S.best = S.best || {}; S.bestiary = S.bestiary || {}; S.runs = S.runs || 0; S.keys = Object.assign({ pause: ' ', s1: '1', s2: '2', s3: '3', s4: '4', up: 'w', down: 's', left: 'a', right: 'd', bestiary: 'b' }, S.keys || {}); S.mute = !!S.mute; S.motion = !!S.motion;
    $('m-run').onclick = () => U.start('run'); $('m-daily').onclick = () => U.start('daily'); $('m-sand').onclick = () => U.start('sandbox'); $('m-best').onclick = () => U.bestiary();
    $('o-mute').checked = S.mute; $('o-motion').checked = S.motion; WW.audio.mute(S.mute); document.body.classList.toggle('calm', S.motion);
    $('o-mute').onchange = e => { S.mute = e.target.checked; WW.audio.mute(S.mute); a.persist(); }; $('o-motion').onchange = e => { S.motion = e.target.checked; document.body.classList.toggle('calm', S.motion); a.persist(); };
    WW.og.onName = n => { const el = $('m-info'); if (el) U.menuInfo(); }; U.menuInfo(); U.titleBtns();
    addEventListener('keydown', e => { if (e.target.tagName === 'INPUT') return; if (e.key.toLowerCase() === S.keys.bestiary) U.bestiary(); if (e.key === 'Escape') { U.closePanel(); } });
  };
  U.titleBtns = () => { const h = document.createElement('button'); h.id = 'btn-menu'; h.textContent = 'MENU'; h.onclick = () => { $('intro').classList.remove('hide'); U.menuInfo(); api.setPaused(true); }; const g = document.querySelector('#bar .grp:nth-child(3)') || $('bar'); $('bar').insertBefore(h, $('readout')); const b = document.createElement('button'); b.textContent = 'BESTIARY'; b.onclick = () => U.bestiary(); $('bar').insertBefore(b, $('readout')); const k = document.createElement('button'); k.textContent = 'CONTROLS'; k.onclick = () => U.controls(); $('bar').insertBefore(k, $('readout')); };
  U.menuInfo = () => { const S = api.save, n = Object.keys(S.bestiary).length, d = WW.dailySeed(); $('m-info').innerHTML = (WW.og.name ? 'Welcome, <b>' + esc(WW.og.name) + '</b>. ' : '') + n + ' species in your Bestiary &middot; best run ' + (S.best.run || 0) + (S.best[d] ? ' &middot; today ' + S.best[d] : ''); };
  U.stopRun = () => { run = null; G0.run = null; mode = 'sandbox'; document.body.classList.remove('inrun'); $('reqbox').innerHTML = ''; $('hud').style.display = 'none'; };
  U.hide = () => { $('intro').classList.add('hide'); };

  /* ------------------------------------------------ starting a run */
  U.start = kind => {
    const S = api.save; U.hide(); U.closePanel(); mode = kind; run = null; matchCache = {}; lowWarned = false; $('reqbox').innerHTML = ''; $('hud').innerHTML = ''; document.body.classList.toggle('inrun', kind !== 'sandbox');
    if (kind === 'sandbox') { api.newWorld(S.seed || 'WRONG-1', true); api.setPaused(false); api.setSpeed(1); api.refreshLaws(); api.caption('Sandbox: every law you have found, no limits.', 3500); return; }
    const daily = kind === 'daily', seed = daily ? WW.dailySeed() : (S.runs === 0 ? 'WRONG-1' : 'RUN-' + ((Math.random() * 90000 + 10000) | 0)), first = !daily && S.runs === 0;
    api.newWorld(seed, true); run = new WW.Run(seed, { daily, tutorial: first }); run.lastTick = 0; G0.run = run; api.setPaused(false); api.setSpeed(1); WW.og.event('run_start', { daily, seed });
    if (first) { U.hook(l => l, 'frozen', true); U.hook(null, 'evolve', true); api.caption("It's cold up north. <b>Make it warmer?</b>", 0); const el = document.querySelector('.law[data-id=frozen]'); if (el) el.classList.add('pulse'); setTimeout(() => api.caption('', 1), 14000); }
    else api.caption('Era 1 &middot; <b>' + (daily ? 'Daily World ' + seed.slice(6) : 'Seed ' + seed) + '</b>', 3500);
    api.refreshLaws(); U.banner('ERA 1', 'Make what the world asks for.'); U.renderReqs(); U.renderHud();
  };
  U.hook = (_, id, on) => hooks.setLaw(id, on);
  const hooks = { setLaw(id, on) { api.applyLaw(id, on, run ? (run.strength[id] || 1) : 1); }, event(type) { WW.sim.event(type); } };
  U.ripple = () => { const r = $('ripple'); r.classList.remove('go'); void r.offsetWidth; r.classList.add('go'); if (!api.save.motion) { const v = $('view'); v.classList.remove('nudge'); void v.offsetWidth; v.classList.add('nudge'); } };

  /* ------------------------------------------------ the law cards */
  U.lawState = id => { if (!run || !api) return { ok: !!api && (api.save.dev || WW.LAW_BY_ID[id].start || api.save.unlocked[id]), why: 'Locked. Made available by a discovery.' }; return { ok: !!run.unlocked[id], why: 'Locked. Claim specimens and finish eras to unlock laws.', forced: run.forced === id }; };
  U.toggle = id => {
    const on = !G0.w.law[id];
    if (run && !run.finished) { const why = on ? run.canEnable(G0.w, id) : (run.forced === id ? 'forced' : null); if (why) { WW.audio.deny(); api.toast('law', why === 'slots' ? 'ALL SLOTS IN USE' : why === 'forced' ? 'A RIVAL GOD HOLDS THIS LAW' : why === 'influence' ? 'NOT ENOUGH INFLUENCE' : 'LOCKED', why === 'slots' ? 'Switch another law off first. A new slot opens each era.' : ''); return false; } }
    hooks.setLaw(id, on); on ? WW.audio.lawOn() : WW.audio.lawOff(); U.ripple(); const el = document.querySelector('.law.pulse'); if (el) el.classList.remove('pulse'); api.caption('', 1);
    if (run && run.tutorial && run.era === 0 && !U.tutDone && id === 'frozen' && !on) { U.tutDone = true; api.caption('The snow melts. The herd spreads out. <b>Give evolution time.</b>', 7000); }
    return true;
  };
  U.dial = (id, dir) => { const s = run ? run.cycleStrength(id, dir) : (() => { const L = WW.STRENGTHS, i = Math.max(0, L.indexOf((G0.w.lawS && G0.w.lawS[id]) || 1)); return L[(i + dir + L.length) % L.length]; })(); if (G0.w.lawS) G0.w.lawS[id] = s; WW.sim.setLawS(id, s); WW.audio.click(); api.refreshLaws(); };
  U.decorate = (el, l) => { if (!G0 || !G0.w) return; const s = (run ? run.strength[l.id] : (G0.w.lawS && G0.w.lawS[l.id])) || 1, b = el.querySelector('.str'); if (b) b.textContent = 'x' + s; el.classList.toggle('noslot', !!(run && !G0.w.law[l.id] && run.unlocked[l.id] && run.activeLaws(G0.w).length >= run.slots())); el.classList.toggle('forced', !!(run && run.forced === l.id)); };

  /* ------------------------------------------------ HUD, requests, banner */
  U.banner = (t, sub) => { const b = $('banner'); b.innerHTML = '<b>' + esc(t) + '</b><span>' + esc(sub || '') + '</span>'; b.classList.remove('go'); void b.offsetWidth; b.classList.add('go'); };
  U.renderHud = () => {
    if (!run) { $('hud').style.display = 'none'; return; } $('hud').style.display = 'block'; const w = G0.w, ERA = WW.ERA_LEN, inEra = Math.max(0, Math.min(1, (w.tick - run.eraStart) / ERA)), slots = run.slots(), used = run.activeLaws(w).length;
    let pips = ''; for (let i = 0; i < slots; i++) pips += '<i class="' + (i < used ? 'full' : '') + '"></i>';
    $('hud').innerHTML = `<div class="hrow"><b>ERA ${run.era + 1}/4</b><span>${fmt(w.tick)}</span><span class="sc">SCORE ${run.result(w).total}</span></div><div class="meter"><i style="width:${(inEra * 100).toFixed(1)}%"></i></div><div class="hrow"><span>INFLUENCE</span><span class="slots" title="Law slots">${pips}</span></div><div class="meter inf ${run.influence < 15 ? 'low' : ''}"><i style="width:${run.influence}%"></i></div><div class="hrow small"><span>${run.daily ? 'DAILY WORLD ' + run.seed.slice(6) : 'RUN'}</span><span>cost ${(run.costPerMin(w)).toFixed(0)}/min &middot; regen ${run.regenPerMin()}</span></div>`;
  };
  U.renderReqs = () => {
    if (!run) return; const el = $('reqbox'); let h = '<h2>SPECIMENS</h2>';
    for (const q of run.requests) { const m = matchCache[q.id]; h += `<div class="req ${q.done ? 'done' : m ? 'ready' : ''}" data-id="${q.id}" title="${esc(q.def.hint)}"><i class="shp" style="${SHAPES[q.def.shape] || ''}"></i><div class="t"><b>${esc(q.def.text)}</b><small>${q.done ? 'Claimed: ' + esc(run.claims.find(c => c.req === q.id).name) : m ? 'Found: ' + esc(m.name) : esc(q.def.hint)}</small></div>${q.done ? '<em>OK</em>' : m ? '<button class="claim">CLAIM</button>' : ''}</div>`; }
    el.innerHTML = h; for (const b of el.querySelectorAll('.claim')) b.onclick = e => { e.stopPropagation(); U.claim(b.closest('.req').dataset.id); };
    for (const r of el.querySelectorAll('.req.ready')) r.onclick = () => { const m = matchCache[r.dataset.id]; if (m) api.findSpecies(m.id); };
  };
  U.claim = id => {
    const q = run.requests.find(x => x.id === id), s = matchCache[id]; if (!q || !s) return; const r = run.claim(G0.w, q, s, hooks); if (!r) return; WW.audio.claim(); WW.og.event('claim', { req: id }); WW.og.achieve('claim_1'); if (run.claims.length >= 5) WW.og.achieve('claim_5');
    api.toast('', 'SPECIMEN CLAIMED +' + r.claim.points, esc(s.name) + ' is recorded in the Bestiary.'); if (r.unlocked) api.toast('law', 'LAW UNLOCKED: ' + r.unlocked.name, r.unlocked.desc); U.bestRecord(s, true); matchCache = {}; api.refreshLaws(); U.renderReqs();
  };
  U.updateMatches = () => { let ch = false; for (const q of run.requests) { if (q.done) continue; let m = null; try { m = WW.matches(G0.w, q.def).filter(s => !run.claims.some(c => c.species === s.id))[0] || null; } catch (e) { } if ((m && m.id) !== (matchCache[q.id] && matchCache[q.id].id)) { if (m) { WW.audio.species(); api.toast('', 'SPECIMEN FOUND', esc(m.name) + ' fits "' + esc(q.def.text) + '". Claim it!'); } matchCache[q.id] = m; ch = true; } } if (ch) U.renderReqs(); };

  /* ------------------------------------------------ per-frame tick */
  U.tick = dt => {
    if (G0.paused || !G0.w) return; document.body.classList.toggle('night', !!G0.w.law.night); WW.audio.setNight(!!G0.w.law.night);
    if (!run || run.finished) return; hudT += dt; reqT += dt;
    if (hudT > 0.25) { hudT = 0; for (const e of run.update(G0.w, hooks)) U.onEvent(e); U.renderHud(); api.refreshLawsLite(); if (run.influence < 15 && !lowWarned) { lowWarned = true; WW.audio.warn(); api.toast('law', 'INFLUENCE RUNNING LOW', 'Switch off an expensive law, or claim a specimen.'); } if (run.influence > 30) lowWarned = false; }
    if (reqT > 1) { reqT = 0; if (!run.finished) U.updateMatches(); }
  };
  U.onEvent = e => {
    if (e.type === 'disaster') { WW.audio.disaster(); U.ripple(); const n = e.kind === 'rival' ? "A RIVAL GOD'S LAW" : WW.DNAME[e.kind]; U.banner(n, e.kind === 'comet' ? 'Something falls from the sky.' : e.kind === 'iceage' ? 'The world grows cold.' : e.kind === 'plague' ? 'Sickness spreads through the herds.' : 'A law is forced on you until the era ends.'); WW.og.event('disaster', { kind: e.kind }); }
    else if (e.type === 'rival') { api.toast('law', 'FORCED LAW: ' + e.law.name, 'It stays on until the era ends and uses a slot.'); api.refreshLaws(); }
    else if (e.type === 'era') { WW.audio.era(); U.banner('ERA ' + (e.era + 1), e.slots + ' law slots'); WW.og.event('era', { era: e.era + 1 }); const d = ['iceage', 'comet', 'plague', 'rival'][e.era - 1]; WW.og.achieve('survive_' + (run.disasters[e.era - 1])); U.renderReqs(); api.refreshLaws(); }
    else if (e.type === 'unlock') { api.toast('law', 'NEW LAW: ' + e.law.name, e.law.desc); api.refreshLaws(); }
    else if (e.type === 'influence-out') { WW.audio.deny(); api.toast('law', 'OUT OF INFLUENCE', e.law.name + ' gave out and switched off.'); api.refreshLaws(); }
    else if (e.type === 'end') U.results(e.result);
  };

  /* ------------------------------------------------ results */
  U.results = r => {
    const S = api.save; S.runs++; const key = run.daily ? run.seed : 'run'; S.best[key] = Math.max(S.best[key] || 0, r.total); if (run.daily) S.best.run = Math.max(S.best.run || 0, 0); else S.best.run = Math.max(S.best.run || 0, r.total); api.persist(); WW.audio.era();
    WW.og.submit(run.daily ? 'daily' : 'best_run', r.total, { mode: run.daily ? 'daily' : 'run' }); WW.og.event('result', { score: r.total, daily: run.daily, specimens: r.specimens, species: r.biodiversity }); WW.og.achieve('finish_run'); if (r.specimens >= 3) WW.og.achieve('claim_3_run');
    api.setPaused(true); const pn = U.panel(`<h1>RUN COMPLETE</h1><div class="kv big"><div>Specimens claimed</div><div>${r.specimens} (+${r.specimenPoints})</div><div>Living species</div><div>${r.biodiversity} (+${r.bioPoints})</div><div>Disasters survived</div><div>${r.disasters}/4 (+${r.disasterPoints})</div><div>Time</div><div>${fmt(r.time)}</div></div><div class="total">SCORE ${r.total}</div><p class="dim">${run.daily ? 'Daily World ' + run.seed.slice(6) + '. Best today: ' + S.best[run.seed] : 'Best run: ' + S.best.run}</p><div class="row"><button class="big" id="r-again">PLAY AGAIN</button><button id="r-best">BESTIARY</button><button id="r-menu">MENU</button></div>`);
    $('r-again').onclick = () => U.start(run.daily ? 'daily' : 'run'); $('r-best').onclick = () => U.bestiary(); $('r-menu').onclick = () => { U.closePanel(); $('intro').classList.remove('hide'); U.menuInfo(); };
  };

  /* ------------------------------------------------ Bestiary */
  U.bestRecord = (s, claimed) => {
    const S = api.save, look = WW.speciesLook(s); if (!look || look.plan === 'blob') return; const e = S.bestiary[s.name] || (S.bestiary[s.name] = { name: s.name, parent: null, frame: look.frame, key: look.key, why: look.why, desc: look.desc, kind: s.kind, tick: s.born, peak: 0, claimed: false, seed: G0.w.seed || '' });
    const par = s.parent >= 0 ? G0.w.species[s.parent] : null; if (par && par.parent >= 0) e.parent = par.name; e.peak = Math.max(e.peak, s.peak || 0); if (claimed) e.claimed = true; api.persist();
    const n = Object.keys(S.bestiary).length; WW.og.achieve('species_1'); [10, 25, 50].forEach(k => { if (n >= k) WW.og.achieve('species_' + k); });
  };
  U.onBranch = s => { if (!nameSeen[s.name]) { nameSeen[s.name] = 1; WW.audio.species(); } U.bestRecord(s, false); };
  U.bestiary = () => {
    const S = api.save, list = Object.values(S.bestiary).sort((a, b) => a.name.localeCompare(b.name)), kids = {}; for (const e of list) (kids[e.parent || ''] = kids[e.parent || ''] || []).push(e);
    const node = e => `<div class="tn"><div class="tc ${e.claimed ? 'cl' : ''}"><img src="${api.thumb({ key: e.key, frame: e.frame })}"><b>${esc(e.name)}</b></div>${(kids[e.name] || []).length ? '<div class="tk">' + kids[e.name].map(node).join('') + '</div>' : ''}</div>`;
    const roots = list.filter(e => !e.parent || !S.bestiary[e.parent]);
    let h = `<h1>BESTIARY</h1><p class="dim">${list.length} species discovered. Gold frames were claimed as specimens.</p>`; if (!list.length) h += '<p>Nothing yet. Start a run and let evolution work.</p>';
    h += '<div class="bgrid">' + list.map(e => `<div class="bc ${e.claimed ? 'cl' : ''}"><img src="${api.thumb({ key: e.key, frame: e.frame })}"><b>${esc(e.name)}</b><small>${esc(e.why || '')}</small><small>${esc((e.desc || []).join(', '))}</small><small>peak ${e.peak} &middot; ${e.kind} &middot; day ${Math.floor(e.tick / WW.DAY) + 1}</small></div>`).join('') + '</div>';
    if (roots.length) h += '<h3>FAMILY TREE</h3><div class="tree">' + roots.map(node).join('') + '</div>';
    U.panel(h + '<div class="row"><button id="p-close">CLOSE</button></div>'); $('p-close').onclick = U.closePanel;
  };
  U.controls = () => {
    const S = api.save, names = { pause: 'Pause', s1: 'Speed 1x', s2: 'Speed 2x', s3: 'Speed 5x', s4: 'Speed 10x', up: 'Pan up', down: 'Pan down', left: 'Pan left', right: 'Pan right', bestiary: 'Bestiary' };
    U.panel('<h1>CONTROLS</h1><p class="dim">Click a key, then press the new one. Clicking a clashing key swaps them.</p><div class="keys">' + Object.keys(names).map(k => `<div><span>${names[k]}</span><button data-k="${k}">${S.keys[k] === ' ' ? 'SPACE' : S.keys[k].toUpperCase()}</button></div>`).join('') + '</div><div class="row"><button id="k-reset">RESET</button><button id="p-close">CLOSE</button></div>'); $('p-close').onclick = U.closePanel;
    $('k-reset').onclick = () => { U.init2(); U.controls(); };
    for (const b of document.querySelectorAll('.keys button')) b.onclick = () => { b.textContent = '...'; const h = e => { e.preventDefault(); e.stopPropagation(); removeEventListener('keydown', h, true); const nk = e.key.length === 1 ? e.key.toLowerCase() : e.key; if (nk !== 'Escape') { const old = S.keys[b.dataset.k], clash = Object.keys(S.keys).find(x => S.keys[x] === nk && x !== b.dataset.k); if (clash) S.keys[clash] = old; S.keys[b.dataset.k] = nk; api.persist(); } U.controls(); }; addEventListener('keydown', h, true); };
  };
  U.init2 = () => { api.save.keys = { pause: ' ', s1: '1', s2: '2', s3: '3', s4: '4', up: 'w', down: 's', left: 'a', right: 'd', bestiary: 'b' }; api.persist(); };
  U.panel = html => { const p = $('panelx'); p.innerHTML = '<div class="card wide">' + html + '</div>'; p.classList.add('on'); return p; };
  U.closePanel = () => { $('panelx').classList.remove('on'); $('panelx').innerHTML = ''; };
})(typeof globalThis !== 'undefined' ? globalThis : window);
