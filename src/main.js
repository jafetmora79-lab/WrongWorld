/* main.js - UI, input, main loop (simulation and rendering are decoupled), persistence, intro demonstration. */
(function () {
  const WW = globalThis.WW, N = 128, TS = 16, $ = id => document.getElementById(id), clamp = (v, a, b) => v < a ? a : v > b ? b : v;
  const KEY = 'wrongworld.v1', SCALES = [1, 2, 3, 4, 6, 8], TNAME = ['Deep water', 'Shallows', 'Sand', 'Grassland', 'Mountain rock', 'River'], SPN = ['Herbivore', 'Predator', 'Stone creature'];
  const save = { found: {}, unlocked: {}, dev: false, introSeen: false, seed: 'WRONG-1' };
  try { Object.assign(save, JSON.parse(localStorage.getItem(KEY) || '{}')); } catch (e) { }
  const persist = () => { try { localStorage.setItem(KEY, JSON.stringify(save)); } catch (e) { } };
  const G = { w: null, speed: 1, paused: false, acc: 0, tab: 'inspect', demo: null, sel: null, fps: 60, tps: 0, tpsC: 0, tpsT: 0, lastDisc: 0, drawn: {} };
  window.WW.game = G;
  const available = id => WW.ui && WW.ui.run() ? WW.ui.lawState(id).ok : (save.dev || WW.LAW_BY_ID[id].start || save.unlocked[id]);

  /* ---------------------------------------------------------------- UI: laws */
  const lawEls = {};
  function buildLaws() {
    const box = $('lawlist'); box.innerHTML = '';
    for (const l of WW.LAWS) {
      const d = document.createElement('div'); d.className = 'law'; d.dataset.id = l.id;
      d.innerHTML = '<canvas width="16" height="16"></canvas><div class="t"><div class="n"></div><div class="d"></div><div class="f"></div></div><span class="dial" title="Law strength"><b class="dm" title="Weaker">-</b><b class="str">x1</b><b class="dp" title="Stronger">+</b></span><div class="sw"></div>'; box.appendChild(d); lawEls[l.id] = d;
      d.onclick = e => { if (e.target.classList.contains('dm') || e.target.classList.contains('dp')) { if (available(l.id)) WW.ui.dial(l.id, e.target.classList.contains('dp') ? 1 : -1); return; } if (e.target.classList.contains('str')) return; if (!available(l.id)) { WW.audio.deny(); return; } WW.ui.toggle(l.id); refreshLaws(); };
    }
    refreshLaws();
  }
  function iconInto(cv, name) { const g = cv.getContext('2d'); g.clearRect(0, 0, 16, 16); WW.spr(g, name, 0, 0); }
  function refreshLaws() {
    for (const l of WW.LAWS) {
      const d = lawEls[l.id], ok = available(l.id), on = G.w && G.w.law[l.id];
      d.classList.toggle('locked', !ok); d.classList.toggle('on', !!(ok && on));
      d.querySelector('.n').textContent = ok ? l.name : '? ? ? ? ?'; d.querySelector('.d').textContent = ok ? l.desc : WW.ui.lawState(l.id).why; WW.ui.decorate(d, l); d.querySelector('.f').textContent = ok && WW.LAW_FAVOURS[l.id] ? 'Favours: ' + WW.LAW_FAVOURS[l.id] : ''; d.title = ok ? [l.name, l.desc, WW.LAW_FAVOURS[l.id] ? 'Favours: ' + WW.LAW_FAVOURS[l.id] : '', 'Cost ' + (WW.LAW_COST[l.id] || 2) + ' Influence/min in Challenge'].filter(Boolean).join(String.fromCharCode(10)) : WW.ui.lawState(l.id).why;
      iconInto(d.querySelector('canvas'), ok ? 'i_law_' + l.id : 'i_lock');
    }
    const box = $('lawlist'), sc = l => (available(l.id) ? 2 : 0) + (G.w && G.w.law[l.id] ? 1 : 0); [...WW.LAWS].sort((x, y) => sc(y) - sc(x)).forEach(l => box.appendChild(lawEls[l.id]));
  }
  function applyLaw(id, v, str) { if (G.w.law[id] !== v && WW.fx) { const k = WW.fx.flip(id, v, G.R, G.w); if (k) WW.sim.event('kick', k); if (WW.fx.hasShake(id) && v) { const vw = $('view'); vw.classList.remove('quake'); void vw.offsetWidth; vw.classList.add('quake'); setTimeout(() => vw.classList.remove('quake'), 1400); } } G.w.law[id] = v; if (v && id === 'immortal') G.w.immAt = G.w.tick; if (G.w.lawS) G.w.lawS[id] = str || 1; WW.sim.setLawS(id, str || 1); WW.sim.setLaw(id, v); refreshLaws(); }
  function refreshLawsLite() { for (const l of WW.LAWS) { const d = lawEls[l.id]; d.classList.toggle('on', !!(available(l.id) && G.w.law[l.id])); WW.ui.decorate(d, l); } }
  function setLaw(id, v) { G.w.law[id] = v; if (v && id === 'immortal') G.w.immAt = G.w.tick; WW.sim.setLaw(id, v); refreshLaws(); }

  /* ---------------------------------------------------------------- UI: inspector, stats, journal */
  function bar(v, col) { return `<div class="bar"><i style="width:${clamp(v, 0, 1) * 100}%;background:${col}"></i></div>`; }
  function inspect() {
    const w = G.w, el = $('tab-inspect'), s = G.sel;
    if (!s) { el.innerHTML = '<div class="hint">Click a tile or a creature to inspect it. Drag to pan, wheel to zoom.</div>'; return; }
    if (s.org !== undefined) {
      const o = w.o, i = s.org; if (!o.alive[i] || o.id[i] !== s.id) { el.innerHTML = '<div class="hint">That creature is gone.</div>'; return; }
      const tile = (o.y[i] | 0) * N + (o.x[i] | 0), T = w.temp[tile];
      el.innerHTML = `<h3>${SPN[o.sp[i]].toUpperCase()}</h3><div class="kv"><div>Age</div><div>${o.age[i] | 0} ticks${w.law.immortal ? ' (no end)' : ''}</div><div>Generation</div><div>${o.gen[i]}</div><div>Energy</div><div>${o.en[i].toFixed(1)}</div><div>Preferred temp</div><div>${o.opt[i].toFixed(1)}°</div><div>Tolerance</div><div>±${o.tol[i].toFixed(1)}°</div><div>Speed trait</div><div>${o.spd[i].toFixed(2)}</div><div>Here now</div><div>${T.toFixed(1)}°</div></div>${bar(o.en[i] / 10, '#7bc95e')}<div class="hint">${Math.abs(T - o.opt[i]) > o.tol[i] ? 'Suffering from the temperature.' : 'Comfortable.'}</div>`;
      return;
    }
    const i = s.ty * N + s.tx;
    el.innerHTML = `<h3>TILE ${s.tx}, ${s.ty}</h3><div class="kv"><div>Terrain</div><div>${TNAME[w.terrain[i]]}${w.tree[i] ? ' + trees' : ''}</div><div>Temperature</div><div>${w.temp[i].toFixed(1)}°</div><div>Moisture</div><div>${(w.moisture[i] * 100) | 0}%</div><div>Fertility</div><div>${(w.fertility[i] * 100) | 0}%</div><div>Vegetation</div><div>${(w.veg[i] * 100) | 0}%</div><div>Fire</div><div>${w.fire[i] > 0 ? ((w.fire[i] * 100) | 0) + '%' : 'none'}</div><div>Minerals</div><div>${(w.mineral[i] * 100) | 0}%</div><div>Crystal</div><div>${w.crystal[i].toFixed(1)}</div><div>Snow</div><div>${(w.snow[i] * 100) | 0}%</div><div>Ash</div><div>${(w.burnt[i] * 100) | 0}%</div></div>${bar(w.veg[i], '#4fa047')}${bar(clamp((w.temp[i] + 10) / 60, 0, 1), w.temp[i] > 38 ? '#e2561a' : '#7fd0e8')}`;
  }
  const COL = { herb: '#d9bd8a', pred: '#e0402a', crys: '#7fffe0', veg: '#7bc95e', fire: '#ff9a2a', crystal: '#9a6fe8' };
  function chart(cv, keys, mx) {
    const g = cv.getContext('2d'), W = cv.width, H = cv.height, h = G.w.hist, n = Math.min(G.w.histN, WW.HIST), st = G.w.histN - n; g.fillStyle = '#0a0807'; g.fillRect(0, 0, W, H);
    g.fillStyle = '#2a2014'; for (let y = 0; y < H; y += 24) g.fillRect(0, y, W, 1);
    let m = mx || 10; if (!mx) for (const k of keys) for (let i = 0; i < n; i++) m = Math.max(m, h[k][(st + i) % WW.HIST]); m *= 1.1;
    for (const k of keys) { g.fillStyle = COL[k]; let py = -1; for (let i = 0; i < n; i++) { const x = Math.floor(i * (W - 1) / (WW.HIST - 1)), y = Math.round(H - 2 - h[k][(st + i) % WW.HIST] / m * (H - 4)); if (py >= 0 && Math.abs(y - py) > 1) g.fillRect(x, Math.min(y, py), 1, Math.abs(y - py)); g.fillRect(x, y, 1, 1); py = y; } }
    cv.dataset.max = m | 0;
  }
  function stats() {
    const w = G.w; chart($('g-pop'), ['herb', 'pred', 'crys']); chart($('g-env'), ['veg', 'fire', 'crystal']);
    const dth = w.deaths, ev = w.ev; let tt = 0, k = 0; for (let i = 0; i < N * N; i++) if (!w.isWater[i]) { tt += w.temp[i]; k++; }
    $('stat-nums').innerHTML = `<h3>WORLD</h3><div class="kv"><div>Herbivores</div><div>${w.cnt[0]}</div><div>Predators</div><div>${w.cnt[1]}</div><div>Stone creatures</div><div>${w.cnt[2]}</div><div>Vegetation</div><div>${(WW.avgVeg(w) * 100) | 0}%</div><div>Burning tiles</div><div>${ev.fireTiles}</div><div>Crystal total</div><div>${WW.crystalTotal(w) | 0}</div><div>Land temp</div><div>${(tt / k).toFixed(1)}°</div><div>Rain</div><div>${(w.rain * 100) | 0}%</div></div><h3>DEATHS</h3><div class="kv"><div>Old age</div><div>${dth.age}</div><div>Starvation</div><div>${dth.starve}</div><div>Temperature</div><div>${dth.heat}</div><div>Fire</div><div>${dth.fire}</div><div>Predation</div><div>${dth.predation}</div></div>`;
  }
  function legend() { $('lg-pop').innerHTML = ['herb', 'pred', 'crys'].map(k => `<span><i style="background:${COL[k]}"></i>${{ herb: 'herbivores', pred: 'predators', crys: 'stone creatures' }[k]}</span>`).join(''); $('lg-env').innerHTML = ['veg', 'fire', 'crystal'].map(k => `<span><i style="background:${COL[k]}"></i>${{ veg: 'vegetation %', fire: 'burning tiles', crystal: 'crystal' }[k]}</span>`).join(''); }
  function journal() {
    const el = $('tab-journal'), f = save.found, n = Object.keys(f).length; let h = `<h3>DISCOVERIES ${n}/${WW.DISCOVERIES.length}</h3>`;
    for (const d of WW.DISCOVERIES) {
      const r = f[d.id];
      if (r) h += `<div class="j"><b>${d.name}</b><p>${d.desc}</p><small>Laws: ${r.laws.length ? r.laws.join(', ') : 'none'}${d.unlocks.length ? '<br>Unlocked: ' + d.unlocks.map(u => WW.LAW_BY_ID[u].name).join(', ') : ''}</small></div>`;
      else h += `<div class="j q"><b>? ? ? ? ?</b><small>${d.hint}</small></div>`;
    }
    h += '<div class="hint"><button id="btn-reset">RESET JOURNAL</button></div>'; el.innerHTML = h; const b = $('btn-reset'); if (b) b.onclick = () => { if (!b.dataset.arm) { b.dataset.arm = 1; b.textContent = 'CLICK AGAIN TO ERASE'; setTimeout(() => { b.dataset.arm = ''; b.textContent = 'RESET JOURNAL'; }, 3000); return; } save.found = {}; save.unlocked = {}; persist(); refreshLaws(); journal(); };
  }
  /* ---------------------------------------------------------------- hatch cinematic: a new species hatches on screen (full the first time a body plan or skin appears, 2 s after that) */
  const POD_PLANS = ['j', 'w', 'gl', 'gh', 'sw', 'b'];
  function hatchShow(s, par, look) {
    if (G.cine || save.hatch === false || G.paused || !$('intro').classList.contains('hide') || G.demo) return false;
    const o = G.w.o; let idx = -1; for (let i = 0; i < o.hw; i++) if (o.alive[i] && o.lin[i] === s.id && !(o.gen[i] > 0 && o.age[i] < WW.EGG_T)) { idx = i; break; } if (idx < 0) return false;
    save.seenForms = save.seenForms || {}; const kp = 'p:' + look.plan, kv = look.variant ? 'v:' + look.variant : null, full = !save.seenForms[kp] || (kv && !save.seenForms[kv]); save.seenForms[kp] = 1; if (kv) save.seenForms[kv] = 1; persist();
    unfollow(); const T = full ? { tWobble: 1.6, tCrack: 3.6, tEmerge: 4.8, tEnd: 5.6 } : { tWobble: 0.5, tCrack: 1.0, tEmerge: 1.5, tEnd: 2.0 };
    WW.anim.cine = Object.assign({ id: o.id[idx], x: o.x[idx], y: o.y[idx], kind: POD_PLANS.indexOf(look.plan) >= 0 ? 'pod' : 'egg', t: 0 }, T);
    G.cine = { idx, id: o.id[idx], s, par, look, full, carded: false, zoomed: false, prev: { cx: R.cx, cy: R.cy, scale: R.scale, speed: G.speed } }; G.speed = 0.08; WW.sim.setSpeed(0.08); return full ? 'full' : 'short';
  }
  function cineTick(dt) {
    const c = G.cine; if (c) {
      const a = WW.anim.cine, o = G.w.o, i = orgIndex(c.id, c.idx);
      if (i >= 0) { c.idx = i; a.x = o.x[i]; a.y = o.y[i]; } a.t += dt; const k = 1 - Math.exp(-dt * 3.2); R.cx += (a.x * TS - R.cx) * k; R.cy += (a.y * TS - 6 - R.cy) * k; R.clampCam();
      if (!c.zoomed && a.t > 0.25) { c.zoomed = true; R.setScale(c.full ? 6 : 4, R.canvas.width / 2, R.canvas.height / 2); }
      if (a.t >= a.tEnd) { if (c.full) { if (!c.carded) hatchCard(); } else cineEnd(false); }
    }
    const b = G.back; if (b) { b.t += dt; const k = 1 - Math.exp(-dt * 4); R.cx += (b.cx - R.cx) * k; R.cy += (b.cy - R.cy) * k; R.clampCam(); if (b.t > 1.1) G.back = null; }
  }
  function cineSkip() { const c = G.cine; if (!c) return; if (c.full && !c.carded) { WW.anim.cine.t = WW.anim.cine.tEmerge + 0.7; hatchCard(); } else if (!c.full) cineEnd(false); }
  function cineEnd(follow) {
    const c = G.cine; if (!c) return; $('hcard').classList.remove('on'); G.speed = c.prev.speed; WW.sim.setSpeed(c.prev.speed); WW.anim.cine = null; G.cine = null;
    if (follow) { const i = orgIndex(c.id, c.idx); if (i >= 0) startFollow(i); return; }
    R.setScale(c.prev.scale, R.canvas.width / 2, R.canvas.height / 2); G.back = { t: 0, cx: c.prev.cx, cy: c.prev.cy };
    if (!c.full) { const old = c.toast; if (old) old(); }
  }
  function hatchCard() {
    const c = G.cine, s = c.s, par = c.par, look = c.look, f = s.found || {}, bar = (n, v) => `<div class="hb"><span>${n}</span><div><i style="width:${clamp(v, 0.06, 1) * 100}%"></i></div></div>`, why = look.why || 'its home range';
    c.carded = true; $('hcard').innerHTML = `<div class="hc"><img class="hp" src="${thumb(look)}"><div class="hk">NEW SPECIES</div><b class="hn">${esc(s.name)}</b><div class="hf">evolved from ${par ? esc(par.name) : 'the ancestors'}</div><div class="hcause">Adapted to: ${esc(s.cause || why)}</div>${bar('SIZE', ((f.size || 1) - 0.5) / 1.5)}${bar('SPEED', ((f.spd || 1) - 0.6) / 1.0)}${bar('WARMTH', (f.opt || 10) / 32)}${bar('HARDINESS', ((f.tol || 12) - 5) / 35)}<div class="hg">Good at: ${esc(why)}.</div><div class="hbtn"><button id="hc-go">CONTINUE</button><button id="hc-fl" class="big">FOLLOW</button></div></div>`;
    $('hcard').classList.add('on'); $('hc-go').onclick = () => cineEnd(false); $('hc-fl').onclick = () => cineEnd(true);
  }
  /* ---------------------------------------------------------------- follow cam: click a creature, the camera trails it, a card keeps its biography */
  const esc = s => String(s).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
  const GIVEN = ['Pim', 'Tosk', 'Velu', 'Mira', 'Dax', 'Orrin', 'Bel', 'Quill', 'Nym', 'Sora', 'Tamsin', 'Ruck', 'Ilo', 'Fenn', 'Zara', 'Kip', 'Oda', 'Brim', 'Lux', 'Yarn'];
  const givenName = id => GIVEN[((id * 2654435761) >>> 0) % GIVEN.length], KINDS = ['grazer', 'stalker', 'crystal being'];
  function orgIndex(id, hint) { const o = G.w.o; if (hint !== undefined && o.alive[hint] && o.id[hint] === id) return hint; for (let i = 0; i < o.hw; i++) if (o.alive[i] && o.id[i] === id) return i; return -1; }
  function startFollow(i) {
    const o = G.w.o, id = o.id[i]; G.follow = { id, i, name: givenName(id), sp: o.sp[i], lin: o.lin[i], dead: false, html: '' };
    G.sel = R.sel = { org: i, id }; WW.sim.follow(id); fcard(); $('fcard').classList.add('on'); setTab('inspect');
  }
  function unfollow() { if (!G.follow) return; G.follow = null; WW.sim.follow(0); $('fcard').classList.remove('on'); }
  function followTick(dt) {
    const f = G.follow; if (!f) return; const i = orgIndex(f.id, f.i);
    if (i >= 0) { f.i = i; const o = G.w.o, k = 1 - Math.exp(-dt * 4.5); R.cx += (o.x[i] * TS - R.cx) * k; R.cy += (o.y[i] * TS - 6 - R.cy) * k; R.clampCam(); } else f.dead = true;
  }
  function fcard() {
    const f = G.follow, el = $('fcard'); if (!f) return; const w = G.w, o = w.o, bio = w.bio && w.bio.id === f.id ? w.bio : null, i = f.dead ? -1 : orgIndex(f.id, f.i);
    const sp = w.species && w.species[f.lin], look = sp ? WW.speciesLook(sp) : null, img = look ? thumb(look) : '';
    const kid = bio && bio.kids ? bio.kids.map(id => orgIndex(id)).find(j => j >= 0) : undefined, dead = f.dead || (bio && bio.dead);
    let h = `<div class="fh">${img ? `<img src="${img}" width="${look ? Math.min(48, (WW.Art.big[look.frame + '_idle_0'] || [0, 0, 32])[2]) : 32}">` : ''}<div class="ft"><b>${f.name}</b><span>${sp ? esc(sp.name) : ''} · ${KINDS[f.sp] || ''}</span></div><button id="fx" title="Release (Esc)">X</button></div>`;
    if (i >= 0) h += `<div class="fk"><span>AGE ${(o.age[i] / WW.DAY).toFixed(1)} DAYS</span><span>GEN ${o.gen[i]}</span><span class="fe"><i style="width:${clamp(o.en[i] / 13 * 100, 3, 100)}%"></i></span></div>`;
    else h += `<div class="fk dead"><span>${bio && bio.cause ? esc(bio.cause.toUpperCase()) : 'GONE'}</span></div>`;
    h += '<div class="flog">' + (bio ? bio.lines.map(l => `<div><i>DAY ${l.day}</i> ${esc(l.txt)}</div>`).join('') : '<div><i>...</i> listening</div>') + '</div>';
    if (dead) h += kid !== undefined ? '<button id="fkid" class="big">FOLLOW A CHILD</button>' : '<div class="fhint">No living young. Click another creature.</div>'; else h += '<div class="fhint">ESC or click empty ground to release</div>';
    if (h !== f.html) { f.html = h; const top = el.querySelector('.flog'); const st = top ? top.scrollTop : 0, atEnd = top ? top.scrollHeight - top.clientHeight - st < 6 : true; el.innerHTML = h; const nl = el.querySelector('.flog'); if (nl) nl.scrollTop = atEnd ? nl.scrollHeight : st; $('fx').onclick = unfollow; const kb = $('fkid'); if (kb) kb.onclick = () => { if (kid !== undefined) startFollow(kid); }; }
  }
  function setTab(t) { G.tab = t; for (const b of document.querySelectorAll('#tabs button')) b.classList.toggle('on', b.dataset.t === t); for (const id of ['inspect', 'stats', 'journal', 'species']) $('tab-' + id).classList.toggle('on', id === t); if (t === 'journal') journal(); if (t === 'species') speciesTab(); if (t === 'stats') stats(); if (t === 'inspect') inspect(); }

  function toast(kind, title, text) { const old = document.querySelectorAll('#toasts .toast'); for (let i = 0; i <= old.length - 3; i++) old[i].remove(); const d = document.createElement('div'); d.className = 'toast ' + kind; d.innerHTML = `<b>${title}</b><span>${text}</span>`; $('toasts').appendChild(d); setTimeout(() => { d.style.transition = 'opacity .6s'; d.style.opacity = 0; setTimeout(() => d.remove(), 700); }, 4500); }
  function caption(html, ms) { const c = $('caption'); c.innerHTML = html; c.classList.add('show'); clearTimeout(caption.t); if (ms) caption.t = setTimeout(() => c.classList.remove('show'), ms); }

  /* ---------------------------------------------------------------- discoveries */
  function checkDisc() { applyFound(WW.checkDiscoveries(G.w, save.found), G.w.tick, WW.LAWS.filter(l => G.w.law[l.id]).map(l => l.name)); }
  function applyFound(found, tick, laws) {
    for (const d of found) { WW.og.achieve('codex_' + d.id);
      save.found[d.id] = { tick, laws, at: Date.now() };
      toast('', 'DISCOVERY: ' + d.name, d.desc);
      for (const u of d.unlocks) if (!save.unlocked[u] && !WW.LAW_BY_ID[u].start) { save.unlocked[u] = true; toast('law', 'LAW UNLOCKED: ' + WW.LAW_BY_ID[u].name, WW.LAW_BY_ID[u].desc); }
      persist(); refreshLaws(); WW.ui.afterProgress(); if (G.tab === 'journal') journal();
    }
  }

  /* ---------------------------------------------------------------- species: thumbnails, branch toasts, the SPECIES tab */
  const thumbs = {};
  function thumb(look) {
    if (thumbs[look.key]) return thumbs[look.key];
    const f = WW.Art.big[look.frame + '_idle_0'] || WW.Art.frames[look.frame + '_idle_0']; if (!f) return '';
    const c = document.createElement('canvas'); c.width = f[2]; c.height = f[3]; c.getContext('2d').drawImage(WW.Art.atlas, f[0], f[1], f[2], f[3], 0, 0, f[2], f[3]);
    return thumbs[look.key] = c.toDataURL();
  }
  function findSpecies(id) {
    const o = G.w.o; for (let i = 0; i < o.hw; i++) if (o.alive[i] && o.lin[i] === id) { R.cx = o.x[i] * TS; R.cy = o.y[i] * TS; R.clampCam(); G.sel = R.sel = { org: i, id: o.id[i] }; setTab('inspect'); return true; }
    return false;
  }
  function speciesEvents(evs) {
    const w = G.w; if (!w || !w.species) return;
    for (const e of evs) {
      const s = w.species[e.id]; if (!s) continue;
      if (e.type === 'branch') {
        WW.ui.onBranch(s); if (WW.ui.quiet(s)) continue;
        const look = WW.speciesLook(s), par = w.species[e.parent], plook = par ? WW.speciesLook(par) : null, hs = hatchShow(s, par, look); if (hs === 'full') continue; const d = document.createElement('div'); d.className = 'toast sp'; d.style.pointerEvents = 'auto'; d.style.cursor = 'pointer';
        d.innerHTML = `<div class="pair">${plook ? `<img src="${thumb(plook)}"><em>&rarr;</em>` : ''}<img src="${thumb(look)}"></div><div><b>NEW SPECIES</b><i>${s.name}</i><span>Adapted to: ${s.cause || look.why}. From ${par ? par.name : '?'}.</span><u>click to find one</u></div>`;
        WW.ui.onBranch(s); d.onclick = () => { findSpecies(e.id); d.remove(); }; const old = document.querySelectorAll('#toasts .toast.sp'); if (old.length >= 1) old[0].remove(); $('toasts').appendChild(d); setTimeout(() => { d.style.transition = 'opacity .6s'; d.style.opacity = 0; setTimeout(() => d.remove(), 700); }, 9000);
      } else if (e.type === 'extinct' && s.peak >= 10 && WW.ui.inLineage(s)) toast('law', 'EXTINCT', s.name + ' is gone for good.');
    }
    if (G.tab === 'species') speciesTab();
  }
  function speciesTab() {
    const w = G.w, S = w.species || [], kids = {}; for (const s of S) (kids[s.parent] = kids[s.parent] || []).push(s);
    let h = `<h3>SPECIES ${S.filter(s => !s.extinct).length} LIVING / ${S.length} EVER</h3><div class="sp-tree">`;
    const walk = (s, d) => { const look = WW.speciesLook(s); h += `<div class="sp-row${s.extinct ? ' dead' : ''}" data-id="${s.id}" style="margin-left:${Math.min(d, 5) * 12}px"><img src="${look ? thumb(look) : ''}"><div><b>${s.name}</b><span>${s.extinct ? 'EXTINCT' : s.count + ' alive'} &middot; peak ${s.peak} &middot; ${s.kind}</span><span>${look ? look.desc.join(', ') : ''}</span></div></div>`; for (const c of kids[s.id] || []) walk(c, d + 1); };
    for (const r of kids[-1] || []) walk(r, 0);
    $('tab-species').innerHTML = h + '</div>';
    for (const el of document.querySelectorAll('.sp-row:not(.dead)')) el.onclick = () => findSpecies(+el.dataset.id);
  }
  WW.speciesTab = speciesTab;

  /* ---------------------------------------------------------------- world lifecycle */
  let R;
  function newWorld(seed, quiet) {
    seed = String(seed || 'WRONG-1').trim() || 'WRONG-1'; save.seed = seed; $('seed').value = WW.parseSeed(seed).name; persist();
    G.w = WW.createWorld(seed); WW.lookReset(); WW.sim.newWorld(seed, save.found); G.acc = 0; unfollow(); if (G.cine) { WW.anim.cine = null; G.cine = null; $('hcard').classList.remove('on'); } G.sel = null; R.sel = null; R.newWorld(G.w); G.lastDisc = 0; refreshLaws(); inspect();
    // look at the most densely forested spot first
    let best = -1, bx = 64, by = 64; for (let y = 8; y < N - 8; y += 4) for (let x = 8; x < N - 8; x += 4) { let c = 0; for (let dy = -6; dy < 6; dy++) for (let dx = -6; dx < 6; dx++) c += G.w.tree[(y + dy) * N + x + dx]; if (c > best) { best = c; bx = x; by = y; } }
    G.forest = [bx, by]; R.cx = bx * TS; R.cy = by * TS; R.clampCam();
    if (!quiet) caption('Seed <b>' + seed + '</b>', 2500);
  }
  function setSpeed(s) { G.speed = s; WW.sim.setSpeed(s); for (const b of document.querySelectorAll('#speeds button')) b.classList.toggle('on', +b.dataset.s === s); }
  function setPaused(p) { G.paused = p; WW.sim.setPaused(p); $('btn-pause').textContent = p ? 'RESUME' : 'PAUSE'; $('btn-pause').classList.toggle('on', p); }

  /* ---------------------------------------------------------------- intro demonstration: three laws, one chain reaction */
  function stopDemo() { if (G.demo) { G.demo.forEach(clearTimeout); G.demo = null; } }
  function demo() {
    stopDemo(); WW.ui.stopRun(); $('intro').classList.add('hide'); newWorld(save.seed === '' ? 'WRONG-1' : save.seed, true); setPaused(false); setSpeed(2); R.setScale(2, R.canvas.width / 2, R.canvas.height / 2); R.cx = G.forest[0] * TS; R.cy = G.forest[1] * TS; R.clampCam();
    const at = (ms, fn) => G.demo.push(setTimeout(fn, ms)); G.demo = [];
    caption('Here is a quiet forest.', 0);
    at(2200, () => { setLaw('fever', true); caption('<b>FEVER FOREST</b><br>Trees warm the air around them.', 0); });
    at(8500, () => { setLaw('spont', true); caption('<b>SPONTANEOUS COMBUSTION</b><br>Anything hot enough catches fire.', 0); });
    at(15500, () => { setLaw('birth', true); caption('<b>BURNING BIRTH</b><br>Where a fire dies, new life begins.<br>But new trees are hot again...', 0); });
    at(25000, () => { caption('Now the world is yours.<br>Change the laws and see what happens.', 6000); save.introSeen = true; persist(); G.demo = null; });
  }

  /* ---------------------------------------------------------------- input */
  function wire() {
    const cv = $('screen'); let drag = null;
    cv.addEventListener('pointerdown', e => { cv.setPointerCapture(e.pointerId); drag = { x: e.clientX, y: e.clientY, moved: 0 }; cv.classList.add('drag'); });
    cv.addEventListener('pointermove', e => { if (!drag) return; const dx = e.clientX - drag.x, dy = e.clientY - drag.y; drag.moved += Math.abs(dx) + Math.abs(dy); if (drag.moved > 8 && G.follow) unfollow(); drag.x = e.clientX; drag.y = e.clientY; R.cx -= dx / R.scale; R.cy -= dy / R.scale; R.clampCam(); });
    cv.addEventListener('pointerup', e => { cv.classList.remove('drag'); if (drag && drag.moved < 5) pick(e); drag = null; });
    cv.addEventListener('wheel', e => { e.preventDefault(); const i = SCALES.indexOf(R.scale), j = clamp(i + (e.deltaY < 0 ? 1 : -1), 0, SCALES.length - 1), r = cv.getBoundingClientRect(); R.setScale(SCALES[j], (e.clientX - r.left) * cv.width / r.width, (e.clientY - r.top) * cv.height / r.height); }, { passive: false });
    function pick(e) {
      if (G.cine) { cineSkip(); return; }
      const r = cv.getBoundingClientRect(), [tx, ty] = R.screenToTile((e.clientX - r.left) * cv.width / r.width, (e.clientY - r.top) * cv.height / r.height), o = G.w.o; let b = -1, bd = 1.2;
      for (let i = 0; i < o.hw; i++) if (o.alive[i]) { const d = Math.hypot(o.x[i] - tx, o.y[i] - 0.4 - ty); if (d < bd) { bd = d; b = i; } }
      if (b >= 0) { G.sel = R.sel = { org: b, id: o.id[b] }; startFollow(b); } else if (tx >= 0 && ty >= 0 && tx < N && ty < N) G.sel = R.sel = { tx: tx | 0, ty: ty | 0 }; else G.sel = R.sel = null;
      if (b < 0) unfollow(); setTab('inspect');
    }
    const mm = $('minimap'); mm.addEventListener('pointerdown', e => { const r = mm.getBoundingClientRect(); R.cx = (e.clientX - r.left) / r.width * N * TS; R.cy = (e.clientY - r.top) / r.height * N * TS; R.clampCam(); });
    $('btn-new').onclick = () => { stopDemo(); WW.ui.start('sandbox', $('seed').value); }; $('seed').addEventListener('keydown', e => { if (e.key === 'Enter') $('btn-new').click(); e.stopPropagation(); });
    $('btn-rand').onclick = () => { const W = ['EMBER', 'MOSS', 'HOLLOW', 'AMBER', 'THORN', 'GLASS', 'RIVEN', 'ASH', 'LUMEN', 'SALT']; $('seed').value = W[(Math.random() * W.length) | 0] + '-' + ((Math.random() * 900 + 100) | 0); $('btn-new').click(); };
    $('btn-pause').onclick = () => setPaused(!G.paused);
    for (const b of document.querySelectorAll('#speeds button')) b.onclick = () => setSpeed(+b.dataset.s);
    for (const b of document.querySelectorAll('#tabs button')) b.onclick = () => setTab(b.dataset.t);
    $('dev').checked = !!save.dev; $('dev').onchange = e => { save.dev = e.target.checked; persist(); refreshLaws(); };
    $('btn-demo').onclick = demo; $('intro-go').onclick = demo; 
    window.addEventListener('keydown', e => { if ((e.key === 'Escape' || e.key === ' ') && G.cine) { cineSkip(); e.preventDefault(); e.stopImmediatePropagation(); return; } if (e.key === 'Escape' && G.follow) { unfollow(); return; } }, true);
    window.addEventListener('keydown', e => {
      if (e.target.tagName === 'INPUT') return; const k = e.key.toLowerCase();
      const K = save.keys || {}; if (k === (K.pause || ' ')) { setPaused(!G.paused); e.preventDefault(); } else if ([K.s1, K.s2, K.s3, K.s4].includes(e.key.toLowerCase())) setSpeed([1, 2, 5, 10][[K.s1, K.s2, K.s3, K.s4].indexOf(e.key.toLowerCase())]);
      else if (k === '+' || k === '=') R.setScale(SCALES[Math.min(SCALES.length - 1, SCALES.indexOf(R.scale) + 1)], R.canvas.width / 2, R.canvas.height / 2); else if (k === '-') R.setScale(SCALES[Math.max(0, SCALES.indexOf(R.scale) - 1)], R.canvas.width / 2, R.canvas.height / 2);
      G.keys = G.keys || {}; G.keys[k] = true;
    });
    window.addEventListener('keyup', e => { if (G.keys) G.keys[e.key.toLowerCase()] = false; });
    window.addEventListener('resize', () => R.resize());
  }

  /* ---------------------------------------------------------------- main loop: fixed-rate simulation, free-running render */
  let last = performance.now(), uiT = 0, mmT = 0, fcT = 0, fpsA = 0, fpsN = 0;
  const PF = WW.perf = { n: 0, dt: new Float32Array(300), cpu: new Float32Array(300), push(d, c) { const i = this.n++ % 300; this.dt[i] = d; this.cpu[i] = c; },
    stats() { const k = Math.min(this.n, 300); if (!k) return null; const q = (a, p) => { const s = Array.from(a.subarray(0, k)).sort((x, y) => x - y); return +s[Math.min(k - 1, Math.floor(p * k))].toFixed(2); };
      return { frames: this.n, fps: Math.round(1000 / q(this.dt, 0.5)), p50: q(this.dt, 0.5), p95: q(this.dt, 0.95), p99: q(this.dt, 0.99), max: q(this.dt, 1), cpu50: q(this.cpu, 0.5), cpu95: q(this.cpu, 0.95) }; } };
  function frame(now) {
    const tf0 = performance.now(), raw = now - last; if (raw > 0 && raw < 1000) PF.push(raw, 0); const pfi = (PF.n - 1) % 300;
    const dt = Math.min(0.1, raw / 1000); last = now; fpsA += dt; fpsN++;
    if (G.keys) { const sp = 140 / R.scale * dt * 2; const K = save.keys || {}; if (G.keys[K.left || 'a'] || G.keys.arrowleft) R.cx -= sp; if (G.keys[K.right || 'd'] || G.keys.arrowright) R.cx += sp; if (G.keys[K.up || 'w'] || G.keys.arrowup) R.cy -= sp; if (G.keys[K.down || 's'] || G.keys.arrowdown) R.cy += sp; R.clampCam(); }
    if (!G.paused && WW.sim.mode === 'local') {
      G.acc += dt * WW.TPS * G.speed; let n = Math.min(Math.floor(G.acc), 40); G.acc -= Math.floor(G.acc); if (G.acc > 1) G.acc = 0; const t0 = performance.now();
      for (let i = 0; i < n; i++) { WW.step(G.w); G.tpsC++; if (G.w.tick % 20 === 0) checkDisc(); if (performance.now() - t0 > 11) break; }
      const ev = G.w.speciesEvents; if (ev && ev.length) { speciesEvents(ev.map(x => ({ type: x.type, id: x.s.id, parent: x.parent ? x.parent.id : -1 }))); ev.length = 0; }
    }
    WW.ui.tick(dt); followTick(dt); cineTick(dt); R.draw(G.w, G.paused ? 0 : dt);
    uiT += dt; mmT += dt; fcT += dt; if (fcT > 0.2) { fcT = 0; if (G.follow) fcard(); }
    if (mmT > 0.25) { mmT = 0; R.drawMinimap(G.w, $('minimap')); }
    if (uiT > 0.25) {
      uiT = 0; if (G.tab === 'inspect') inspect(); else if (G.tab === 'stats') stats(); else if (G.tab === 'species') speciesTab();
      $('r-org').textContent = 'ORGS ' + WW.totalOrgs(G.w); $('clock').textContent = 'DAY ' + (Math.floor(G.w.tick / WW.DAY) + 1) + (G.w.law.night ? ' - NIGHT' : '');
    }
    if (fpsA > 0.5) { { const st = PF.stats(); $('r-fps').title = 'frames per second, and 95th-percentile frame time in ms'; $('r-fps').textContent = 'FPS ' + Math.round(fpsN / fpsA) + (st ? ' P95 ' + Math.round(st.p95) : ''); } $('r-tps').textContent = 'TPS ' + (WW.sim.mode === 'worker' ? WW.sim.tps : Math.round(G.tpsC / fpsA)); fpsA = 0; fpsN = 0; G.tpsC = 0; }
    PF.cpu[pfi] = performance.now() - tf0; requestAnimationFrame(frame);
  }

  WW.sim.init(() => G.w, m => applyFound(m.ids.map(id => WW.DISC_BY_ID[id]), m.tick, m.laws)); WW.sim.onSpecies = speciesEvents;
  WW.Art.load().then(() => {
    R = null; if (!/canvas=1/.test(location.search) && WW.GLRenderer) { try { R = new WW.GLRenderer($('screen')); R.gl_ok = true; } catch (e) { console.warn('WebGL2 unavailable, using Canvas2D:', e.message); R = null; } } if (!R) R = new WW.Renderer($('screen')); G.R = R; WW.renderer = R.gl_ok ? 'webgl2' : 'canvas2d'; buildLaws(); legend(); wire(); WW.ui.init({ G, save, persist, newWorld, setPaused, setSpeed, refreshLaws, refreshLawsLite, caption, toast, findSpecies, thumb, applyLaw }); WW.og.init(); R.resize(); newWorld(save.seed, true); setTab('inspect');
    
    if (location.search.includes('demo=1')) demo(); WW.ui.afterProgress(); if (location.search.includes('start=')) WW.ui.start(/start=(\w+)/.exec(location.search)[1]);
    if (location.search.includes('showcase=1')) setTimeout(() => { $('intro').classList.add('hide'); WW.showcase(true); }, 400);
    $('btn-show').onclick = () => WW.showcase(!WW.game.R.show);
    addEventListener('keydown', e => { if (e.key === 'c' && !/INPUT|TEXTAREA/.test((e.target || {}).tagName || '')) WW.showcase(!WW.game.R.show); });
    requestAnimationFrame(t => { last = t; frame(t); });
  });
})();
