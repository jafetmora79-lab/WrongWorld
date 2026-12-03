/* ui.js - the run layer's interface: title menu, run HUD, specimen requests, law slots and dials, era banner, results, Bestiary, settings.
 * Game rules live in run.js; this file only shows them and forwards the player's clicks. */
(function (G) {
  const WW = G.WW = G.WW || {}, $ = id => document.getElementById(id), U = WW.ui = {}; let api = null, G0 = null, run = null, hudT = 0, reqT = 0, matchCache = {}, lowWarned = false, nameSeen = {}, mode = 'sandbox';
  const SHAPES = { circle: 'border-radius:50%', square: '', triangle: 'clip-path:polygon(50% 0,100% 100%,0 100%)', diamond: 'clip-path:polygon(50% 0,100% 50%,50% 100%,0 50%)', hex: 'clip-path:polygon(25% 0,75% 0,100% 50%,75% 100%,25% 100%,0 50%)' };
  const pad = n => String(n).padStart(2, '0'), fmt = t => { const s = Math.floor(t / 20); return Math.floor(s / 60) + ':' + pad(s % 60); };
  const esc = s => String(s).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
  U.root = s => { const S = G0.w.species; let p = s, d = 0; while (p && p.parent >= 0 && d++ < 40) p = S[p.parent]; return p; };
  U.inLineage = s => { if (!run || run.chosen === undefined || run.chosen === null) return true; const r = U.root(s); return !!r && r.sp === run.chosen; };
  U.quiet = s => !!run && !U.inLineage(s);
  U.lineageAlive = () => { const S = G0.w.species || []; return S.some(s => s.count > 0 && U.inLineage(s)); };
  const trend = { t: [], tk: 0 };
  U.trendSample = () => { const w = G0.w, o = w.o, S = w.species || [], inl = S.map(s => U.inLineage(s)); let n = 0, a = [0, 0, 0, 0]; for (let i = 0; i < o.hw; i++) if (o.alive[i] && inl[o.lin[i]]) { n++; a[0] += o.opt[i]; a[1] += o.tol[i]; a[2] += o.spd[i]; a[3] += o.size[i]; } if (!n) return; trend.t.push([a[0] / n / 32, a[1] / n / 22, a[2] / n / 1.6, a[3] / n / 2]); if (trend.t.length > 200) trend.t.shift(); U.drawTrend(); };
  U.drawTrend = () => { const cv = $('trend'); if (!cv) return; const g = cv.getContext('2d'), W = cv.width, H = cv.height; g.fillStyle = '#150f09'; g.fillRect(0, 0, W, H); const C = ['#e0402a', '#9a6fe8', '#7bc95e', '#d9bd8a'], n = trend.t.length; for (let k = 0; k < 4; k++) { g.fillStyle = C[k]; for (let i = 0; i < n; i++) g.fillRect(Math.floor(i * (W - 1) / 199), Math.round(H - 3 - Math.min(1, trend.t[i][k]) * (H - 6)), 1, 2); } };
  U.run = () => run; U.mode = () => mode;
  U.init = a => {
    api = a; G0 = a.G; const S = a.save; S.best = S.best || {}; S.bestiary = S.bestiary || {}; S.runs = S.runs || 0; S.keys = Object.assign({ pause: ' ', s1: '1', s2: '2', s3: '3', s4: '4', up: 'w', down: 's', left: 'a', right: 'd', bestiary: 'b' }, S.keys || {}); S.mute = !!S.mute; S.motion = !!S.motion;
    $('m-run').onclick = () => U.start('run'); $('m-daily').onclick = () => U.start('daily'); $('m-sand').onclick = () => U.start('sandbox'); S.claimedReq = S.claimedReq || {}; S.found = S.found || {}; U.fillTypes(); $('m-best').onclick = () => U.bestiary();
    $('o-mute').checked = S.mute; $('o-motion').checked = S.motion; WW.audio.mute(S.mute); document.body.classList.toggle('calm', S.motion);
    $('o-hatch').checked = S.hatch !== false; $('o-hatch').onchange = e => { S.hatch = e.target.checked; a.persist(); };
    $('o-mute').onchange = e => { S.mute = e.target.checked; WW.audio.mute(S.mute); a.persist(); }; $('o-motion').onchange = e => { S.motion = e.target.checked; document.body.classList.toggle('calm', S.motion); a.persist(); };
    WW.og.onName = n => { const el = $('m-info'); if (el) U.menuInfo(); }; U.menuInfo(); U.titleBtns();
    addEventListener('keydown', e => { if (e.target.tagName === 'INPUT') return; if (e.key.toLowerCase() === S.keys.bestiary) U.bestiary(); if (e.key === 'Escape') { U.closePanel(); } });
  };
  U.titleBtns = () => { const h = document.createElement('button'); h.id = 'btn-menu'; h.textContent = 'MENU'; h.onclick = () => { $('intro').classList.remove('hide'); U.menuInfo(); api.setPaused(true); }; const g = document.querySelector('#bar .grp:nth-child(3)') || $('bar'); $('bar').insertBefore(h, $('readout')); const b = document.createElement('button'); b.textContent = 'BESTIARY'; b.onclick = () => U.bestiary(); $('bar').insertBefore(b, $('readout')); const k = document.createElement('button'); k.textContent = 'CONTROLS'; k.onclick = () => U.controls(); $('bar').insertBefore(k, $('readout')); };
  U.menuInfo = () => { const S = api.save, n = Object.keys(S.bestiary).length, d = WW.dailySeed(); $('m-info').innerHTML = (WW.og.name ? 'Welcome, <b>' + esc(WW.og.name) + '</b>. ' : '') + n + ' species in your Bestiary &middot; best run ' + (S.best.run || 0) + (S.best[d] ? ' &middot; today ' + S.best[d] : ''); };
  U.stopRun = () => { run = null; if ($('trend')) $('trend').style.display = 'none'; G0.run = null; mode = 'sandbox'; document.body.classList.remove('inrun'); $('reqbox').innerHTML = ''; $('hud').style.display = 'none'; };
  U.hide = () => { $('intro').classList.add('hide'); };

  /* ------------------------------------------------ starting a run */
  U.start = (kind, seedName) => {
    const S = api.save; U.hide(); U.closePanel(); mode = kind; run = null; matchCache = {}; lowWarned = false; $('reqbox').innerHTML = ''; $('hud').innerHTML = ''; document.body.classList.toggle('inrun', kind !== 'sandbox'); G0.run = null; if ($('trend')) $('trend').style.display = 'none'; sbOffered = false;
    if (kind === 'sandbox') { const nm = WW.parseSeed(seedName || S.seed || 'WRONG-1').name, ty = U.typeOk(S.wtype) ? S.wtype : 'temperate'; S.wtype = ty; $('wtype').value = ty; api.newWorld(nm + (ty === 'temperate' ? '' : '|' + ty), true); api.setPaused(false); api.setSpeed(1); U.sbInit(); api.refreshLaws(); U.renderReqs(); U.renderHud(); api.caption(S.introSeen ? 'Your world. Switch laws on and off, and watch what evolves.' : 'This world is yours. <b>Switch a law on</b> and watch what it does.', 4500); S.introSeen = true; api.persist(); return; }
    const daily = kind === 'daily', seed = daily ? WW.dailySeed() : (S.runs === 0 ? 'WRONG-1' : 'RUN-' + ((Math.random() * 90000 + 10000) | 0)), first = !daily && S.runs === 0;
    api.newWorld(seed, true); run = new WW.Run(seed, { daily, tutorial: first }); run.lastTick = 0; G0.run = run; api.setPaused(false); api.setSpeed(1); WW.og.event('run_start', { daily, seed });
    if (first) { U.hook(l => l, 'frozen', true); U.hook(null, 'evolve', true); api.caption("It's cold up north. <b>Make it warmer?</b>", 0); const el = document.querySelector('.law[data-id=frozen]'); if (el) el.classList.add('pulse'); setTimeout(() => api.caption('', 1), 14000); }
    else api.caption('Era 1 &middot; <b>' + (daily ? 'Daily World ' + seed.slice(6) : 'Seed ' + seed) + '</b>', 3500);
    trend.t = []; if (!$('trend')) { const c = document.createElement('canvas'); c.id = 'trend'; c.width = 230; c.height = 56; c.title = 'Average traits of your lineage over time: heat preference (red), tolerance (violet), speed (green), size (tan)'; $('view').appendChild(c); } $('trend').style.display = 'block'; U.drawTrend();
    api.refreshLaws(); U.renderReqs(); U.renderHud(); if (first) { run.chosen = 0; U.banner('ERA 1', 'Make what the world asks for.'); } else U.chooseLineage();
  };
  U.chooseLineage = () => {
    api.setPaused(true); const p = U.panel('<h1>CHOOSE YOUR LINEAGE</h1><p>Guard one founder. If its whole line dies out, the run is lost.</p><div class="row"><button class="big pick" data-sp="0">GRAZERS<br><small>plant eaters, forgiving</small></button><button class="big pick" data-sp="1">STALKERS<br><small>hunters, need prey</small></button></div>');
    for (const b of p.querySelectorAll('.pick')) b.onclick = () => { run.chosen = +b.dataset.sp; U.closePanel(); api.setPaused(false); U.banner('ERA 1', 'Keep your ' + (run.chosen ? 'stalkers' : 'grazers') + ' alive. Make what the world asks for.'); };
  };
  U.hook = (_, id, on) => hooks.setLaw(id, on);
  const hooks = { setLaw(id, on) { api.applyLaw(id, on, run ? (run.strength[id] || 1) : 1); }, event(type, arg) { WW.sim.event(type, arg); } };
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
  U.dial = (id, dir) => { const s = run ? run.cycleStrength(id, dir) : (() => { const L = WW.STRENGTHS, i = Math.max(0, L.indexOf((G0.w.lawS && G0.w.lawS[id]) || 1)); return L[Math.max(0, Math.min(L.length - 1, i + dir))]; })(); if (G0.w.lawS) G0.w.lawS[id] = s; WW.sim.setLawS(id, s); WW.audio.click(); api.refreshLaws(); };
  U.decorate = (el, l) => { if (!G0 || !G0.w) return; const s = (run ? run.strength[l.id] : (G0.w.lawS && G0.w.lawS[l.id])) || 1, b = el.querySelector('.str'); if (b) b.textContent = 'x' + s; el.classList.toggle('noslot', !!(run && !G0.w.law[l.id] && run.unlocked[l.id] && run.activeLaws(G0.w).length >= run.slots())); el.classList.toggle('forced', !!(run && run.forced === l.id)); };

  /* ------------------------------------------------ HUD, requests, banner */
  U.banner = (t, sub) => { const b = $('banner'); b.innerHTML = '<b>' + esc(t) + '</b><span>' + esc(sub || '') + '</span>'; b.classList.remove('go'); void b.offsetWidth; b.classList.add('go'); };
  U.renderHud = () => {
    if (!run) { if (mode !== 'sandbox') { $('hud').style.display = 'none'; return; } const S = api.save; $('hud').style.display = 'block'; $('hud').innerHTML = `<div class="hrow"><b>SANDBOX</b><span>DAY ${Math.floor(G0.w.tick / WW.DAY) + 1}</span></div><div class="hrow small"><span>BESTIARY</span><span>${Object.keys(S.bestiary).length} / ${BEST_GOAL}</span></div><div class="meter"><i style="width:${Math.min(100, Object.keys(S.bestiary).length / BEST_GOAL * 100)}%"></i></div><div class="hrow small"><span>CODEX</span><span>${Object.keys(S.found).length} / ${WW.DISCOVERIES.length}</span></div><div class="hrow small"><span>BOUNTIES</span><span>${Object.keys(S.claimedReq).length} claimed</span></div>`; return; } $('hud').style.display = 'block'; const w = G0.w, ERA = WW.ERA_LEN, inEra = Math.max(0, Math.min(1, (w.tick - run.eraStart) / ERA)), slots = run.slots(), used = run.activeLaws(w).length;
    let pips = ''; for (let i = 0; i < slots; i++) pips += '<i class="' + (i < used ? 'full' : '') + '"></i>';
    $('hud').innerHTML = `<div class="hrow"><b>ERA ${run.era + 1}/4</b><span>${fmt(w.tick)}</span><span class="sc">SCORE ${run.result(w).total}</span></div><div class="meter"><i style="width:${(inEra * 100).toFixed(1)}%"></i></div><div class="hrow"><span>INFLUENCE</span><span class="slots" title="Law slots">${pips}</span></div><div class="meter inf ${run.influence < 15 ? 'low' : ''}"><i style="width:${run.influence}%"></i></div>${run.warned && !run.disasterDone ? '<div class="warn">' + (run.disasters[run.era] === 'rival' ? "RIVAL GOD'S LAW" : WW.DNAME[run.disasters[run.era]]) + ' IN ' + fmt(run.countdown(w)) + '<small>Soften: ' + (WW.SOFT[run.disasters[run.era]].map(i => WW.LAW_BY_ID[i].name).join(', ') || 'keep a slot free') + '</small></div>' : ''}<div class="hrow small"><span>${run.daily ? 'DAILY WORLD ' + run.seed.slice(6) : 'RUN'}</span><span>cost ${(run.costPerMin(w)).toFixed(0)}/min &middot; regen ${run.regenPerMin()}</span></div>`;
  };
  U.renderReqs = () => {
    const cur = run ? run.requests : sb.requests; if (!cur) return; const el = $('reqbox'); let h = run ? '<h2>SPECIMENS</h2>' : '<h2>BOUNTIES</h2>';
    for (const q of cur) { const m = matchCache[q.id]; h += `<div class="req ${q.done ? 'done' : m ? 'ready' : ''}" data-id="${q.id}" title="${esc(q.def.hint)}"><i class="shp" style="${SHAPES[q.def.shape] || ''}"></i><div class="t"><b>${esc(q.def.text)}</b><small>${q.done ? 'Claimed: ' + esc(run ? run.claims.find(c => c.req === q.id).name : '') : m ? 'Found: ' + esc(m.name) : q.prog ? 'Holding ' + esc(q.prog.name) + ': keep it alive ' + fmt(q.def.hold - q.held) : esc(q.def.hint)}</small></div>${q.done ? '<em>OK</em>' : m ? '<button class="claim">CLAIM</button>' : ''}</div>`; }
    el.innerHTML = h; for (const b of el.querySelectorAll('.claim')) b.onclick = e => { e.stopPropagation(); U.claim(b.closest('.req').dataset.id); };
    for (const r of el.querySelectorAll('.req.ready')) r.onclick = () => { const m = matchCache[r.dataset.id]; if (m) api.findSpecies(m.id); };
  };
  U.claim = id => {
    if (!run) return U.sbClaim(id);
    const q = run.requests.find(x => x.id === id), s = matchCache[id]; if (!q || !s) return; const r = run.claim(G0.w, q, s, hooks); if (!r) return; WW.audio.claim(); WW.og.event('claim', { req: id }); WW.og.achieve('claim_1'); if (run.claims.length >= 5) WW.og.achieve('claim_5');
    api.toast('', 'SPECIMEN CLAIMED +' + r.claim.points, esc(s.name) + ' is recorded in the Bestiary.'); if (r.unlocked) api.toast('law', 'LAW UNLOCKED: ' + r.unlocked.name, r.unlocked.desc); U.bestRecord(s, true); matchCache = {}; api.refreshLaws(); U.renderReqs();
  };
  U.updateMatches = () => { let ch = false; const claims = run ? run.claims : sb.claims; for (const q of (run ? run.requests : sb.requests) || []) { if (q.done) continue; let m = null; try { m = WW.matches(G0.w, q.def).filter(s => !claims.some(c => c.species === s.id))[0] || null; } catch (e) { } const tk = G0.w.tick; if (m && m.id === q.mid) { q.held = tk - q.since; } else { q.mid = m ? m.id : null; q.since = tk; q.held = 0; } if (m && q.held < q.def.hold) { q.prog = m; m = null; } else q.prog = null; if ((m && m.id) !== (matchCache[q.id] && matchCache[q.id].id)) { if (m) { WW.audio.species(); api.toast('', 'SPECIMEN FOUND', esc(m.name) + ' fits "' + esc(q.def.text) + '". Claim it!'); } matchCache[q.id] = m; ch = true; } } if (ch) U.renderReqs(); };

  /* ------------------------------------------------ per-frame tick */
  U.tick = dt => {
    if (G0.paused || !G0.w) return; document.body.classList.toggle('night', !!G0.w.law.night); WW.audio.setNight(!!G0.w.law.night);
    if (!run) { if (mode === 'sandbox') U.sbTick(dt); return; }
    if (!run || run.finished) return; hudT += dt; reqT += dt;
    if (hudT > 0.25) { hudT = 0; for (const e of run.update(G0.w, hooks)) U.onEvent(e); U.renderHud(); api.refreshLawsLite(); if (run.influence < 15 && !lowWarned) { lowWarned = true; WW.audio.warn(); api.toast('law', 'INFLUENCE RUNNING LOW', 'Switch off an expensive law, or claim a specimen.'); } if (run.influence > 30) lowWarned = false; }
    if (reqT > 1) { reqT = 0; if (!run.finished) { U.updateMatches(); if (G0.w.tick > 500) { if (WW.totalOrgs(G0.w) === 0) U.over('EVERYTHING DIED', 'Nothing is left alive in this world.'); else if (run.chosen !== undefined && !U.lineageAlive()) U.over('LINEAGE LOST', 'Your ' + (run.chosen ? 'stalkers' : 'grazers') + ' and all their descendants are gone.'); } if (G0.w.tick - trend.tk >= 100) { trend.tk = G0.w.tick; U.trendSample(); } } }
  };
  U.over = (title, why) => { if (run.finished) return; run.finished = true; U.results(run.result(G0.w), title, why); };
  U.onEvent = e => {
    if (e.type === 'warning') { WW.audio.warn(); U.banner(WW.DNAME[e.kind] + ' IN 0:30', e.soft.length ? 'Soften it with: ' + e.soft.join(', ') : 'Free a slot to prepare.'); return; }
    if (e.type === 'severity') { api.toast(e.sev < 1 ? '' : 'law', WW.DNAME[e.kind] + (e.sev < 0.75 ? ' SOFTENED' : e.sev < 1 ? ' REDUCED' : ' HITS FULL FORCE'), 'Strength ' + Math.round(e.sev * 100) + '%'); }
    if (e.type === 'disaster') { WW.audio.disaster(); U.ripple(); const n = e.kind === 'rival' ? "A RIVAL GOD'S LAW" : WW.DNAME[e.kind]; U.banner(n, e.kind === 'comet' ? 'Something falls from the sky.' : e.kind === 'iceage' ? 'The world grows cold.' : e.kind === 'plague' ? 'Sickness spreads through the herds.' : 'A law is forced on you until the era ends.'); WW.og.event('disaster', { kind: e.kind }); }
    else if (e.type === 'rival') { api.toast('law', 'FORCED LAW: ' + e.law.name, 'It stays on until the era ends and uses a slot.'); api.refreshLaws(); }
    else if (e.type === 'era') { WW.audio.era(); U.banner('ERA ' + (e.era + 1), e.slots + ' law slots'); WW.og.event('era', { era: e.era + 1 }); const d = ['iceage', 'comet', 'plague', 'rival'][e.era - 1]; WW.og.achieve('survive_' + (run.disasters[e.era - 1])); U.renderReqs(); api.refreshLaws(); }
    else if (e.type === 'unlock') { api.toast('law', 'NEW LAW: ' + e.law.name, e.law.desc); api.refreshLaws(); }
    else if (e.type === 'influence-out') { WW.audio.deny(); api.toast('law', 'OUT OF INFLUENCE', e.law.name + ' gave out and switched off.'); api.refreshLaws(); }
    else if (e.type === 'end') U.results(e.result);
  };

  /* ------------------------------------------------ results */
  U.results = (r, title, why) => {
    const S = api.save; S.runs++; const key = run.daily ? run.seed : 'run'; S.best[key] = Math.max(S.best[key] || 0, r.total); if (run.daily) S.best.run = Math.max(S.best.run || 0, 0); else S.best.run = Math.max(S.best.run || 0, r.total); api.persist(); WW.audio.era();
    WW.og.submit(run.daily ? 'daily' : 'best_run', r.total, { mode: run.daily ? 'daily' : 'run' }); WW.og.event('result', { score: r.total, daily: run.daily, specimens: r.specimens, species: r.biodiversity }); WW.og.achieve('finish_run'); if (r.specimens >= 3) WW.og.achieve('claim_3_run');
    api.setPaused(true); const pn = U.panel(`<h1>${title || 'RUN COMPLETE'}</h1>${why ? '<p class="dim">' + why + '</p>' : ''}${title ? '<div class="recap">' + Object.values(S.bestiary).filter(e => e.seed === run.seed).slice(-8).map(e => '<img title="' + esc(e.name) + '" src="' + api.thumb({ key: e.key, frame: e.frame }) + '">').join('') + '</div>' : ''}<div class="kv big"><div>Specimens claimed</div><div>${r.specimens} (+${r.specimenPoints})</div><div>Living species</div><div>${r.biodiversity} (+${r.bioPoints})</div><div>Disasters survived</div><div>${r.disasters}/4 (+${r.disasterPoints})</div><div>Time</div><div>${fmt(r.time)}</div></div><div class="total">SCORE ${r.total}</div><p class="dim">${run.daily ? 'Daily World ' + run.seed.slice(6) + '. Best today: ' + S.best[run.seed] : 'Best run: ' + S.best.run}</p><div class="row"><button class="big" id="r-again">PLAY AGAIN</button><button id="r-best">BESTIARY</button><button id="r-menu">MENU</button></div>`);
    $('r-again').onclick = () => U.start(run.daily ? 'daily' : 'run'); $('r-best').onclick = () => U.bestiary(); $('r-menu').onclick = () => { U.closePanel(); $('intro').classList.remove('hide'); U.menuInfo(); };
  };

  /* ------------------------------------------------ Bestiary */
  U.bestRecord = (s, claimed) => {
    const S = api.save, look = WW.speciesLook(s); if (!look || look.plan === 'blob') return; const e = S.bestiary[s.name] || (S.bestiary[s.name] = { name: s.name, parent: null, frame: look.frame, key: look.key, why: s.cause || look.why, desc: look.desc, kind: s.kind, tick: s.born, peak: 0, claimed: false, seed: G0.w.seed || '' });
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

  /* ------------------------------------------------ sandbox: soft goals, unlocks, world types, reseed */
  const sb = { requests: null, claims: [] }, BEST_GOAL = 50, ORDER = ['evolve', 'frozen', 'crystal', 'mutate', 'lowgrav', 'inverse', 'blood', 'stone', 'longnight', 'seas', 'bloom', 'plague'], TYPE_NEED = { temperate: 0, archipelago: 2, highlands: 4, frostland: 6, badlands: 8 };
  let sbOffered = false, sbT = 0, sbH = 0;
  U.progress = () => Object.keys(api.save.found).length + Object.keys(api.save.claimedReq).length;
  U.typeOk = t => !!WW.WORLD_TYPES[t] && U.progress() >= TYPE_NEED[t];
  U.fillTypes = () => { const el = $('wtype'), S = api.save, p = U.progress(); el.innerHTML = Object.keys(WW.WORLD_TYPES).map(t => U.typeOk(t) ? `<option value="${t}">${WW.WORLD_TYPES[t]}</option>` : `<option value="${t}" disabled>${WW.WORLD_TYPES[t]} (${TYPE_NEED[t] - p} more discoveries)</option>`).join(''); el.value = U.typeOk(S.wtype) ? S.wtype : 'temperate'; };
  U.afterProgress = () => { const S = api.save; S.seenTypes = S.seenTypes || { temperate: 1 }; const nw = []; for (const t in WW.WORLD_TYPES) if (U.typeOk(t) && !S.seenTypes[t]) { S.seenTypes[t] = 1; nw.push(WW.WORLD_TYPES[t]); } if (nw.length) api.toast('law', nw.length === 1 ? 'NEW WORLD UNLOCKED: ' + nw[0].toUpperCase() : nw.length + ' NEW WORLDS UNLOCKED', (nw.length === 1 ? '' : nw.join(', ') + '. ') + 'Pick from the WORLD menu, then press NEW WORLD.'); api.persist(); U.fillTypes(); };
  U.sbInit = () => {
    const S = api.save; S.claimedReq = S.claimedReq || {}; S.bounties = (S.bounties || []).filter(id => WW.REQ_BY_ID[id] && !S.claimedReq[id] && !WW.REQ_BY_ID[id].world); sb.claims = []; matchCache = {};
    const sig = WW.REQUESTS.find(r => r.world === (S.wtype || 'temperate') && !S.claimedReq[r.id]);
    while (S.bounties.length < 3) { const id = U.nextBounty(); if (!id) break; S.bounties.push(id); }
    sb.requests = S.bounties.map(id => ({ id, def: WW.REQ_BY_ID[id], done: false })); if (sig) sb.requests.unshift({ id: sig.id, def: sig, done: false }); U.fillTypes(); $('wtype').onchange = e => { S.wtype = e.target.value; api.persist(); }; api.persist();
  };
  U.nextBounty = () => { const S = api.save, n = Object.keys(S.claimedReq).length, tmax = Math.min(3, 1 + Math.floor(n / 3)), pool = (WW.REACHABLE || []).filter(id => !S.claimedReq[id] && S.bounties.indexOf(id) < 0 && WW.REQ_BY_ID[id].tier <= tmax); return pool.length ? pool[(Math.random() * pool.length) | 0] : null; };
  U.sbClaim = id => {
    const S = api.save, q = sb.requests.find(x => x.id === id), s = matchCache[id]; if (!q || !s) return; sb.claims.push({ species: s.id }); S.claimedReq[id] = 1; S.bounties = S.bounties.filter(x => x !== id);
    WW.audio.claim(); WW.og.event('claim', { req: id }); WW.og.achieve('claim_1'); if (Object.keys(S.claimedReq).length >= 5) WW.og.achieve('claim_5');
    api.toast('', 'BOUNTY CLAIMED', esc(s.name) + ' is recorded in the Bestiary.'); const u = ORDER.find(l => !S.unlocked[l] && !WW.LAW_BY_ID[l].start); if (u) { S.unlocked[u] = true; api.toast('law', 'LAW UNLOCKED: ' + WW.LAW_BY_ID[u].name, WW.LAW_BY_ID[u].desc); }
    U.bestRecord(s, true); matchCache = {}; U.sbInit(); api.refreshLaws(); U.renderReqs(); U.afterProgress();
  };
  U.sbTick = dt => {
    sbT += dt; sbH += dt; if (sbH > 1) { sbH = 0; U.renderHud(); }
    if (sbT > 1) { sbT = 0; if (sb.requests) U.updateMatches(); if (!sbOffered && G0.w.tick > 300 && WW.totalOrgs(G0.w) === 0) { sbOffered = true; U.offerReseed(); } if (WW.totalOrgs(G0.w) > 0) sbOffered = false; }
  };
  U.offerReseed = () => {
    const p = U.panel('<h1>EVERYTHING HAS DIED</h1><p>The world is silent. Life can begin again from the ancestor blob, with your laws still in place.</p><div class="row"><button class="big" id="rs-go">RESEED FROM THE ANCESTOR BLOB</button><button id="rs-no">KEEP WATCHING</button></div>');
    $('rs-go').onclick = () => { const r = WW.sim.reseed(); if (r && G0.R) { G0.R.cx = r[0] * 16; G0.R.cy = r[1] * 16; G0.R.clampCam(); } U.closePanel(); api.setPaused(false); WW.audio.species(); api.caption('Life begins again.', 3000); };
    $('rs-no').onclick = U.closePanel;
  };
})(typeof globalThis !== 'undefined' ? globalThis : window);
