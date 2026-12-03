/* run.js - the run layer: eras, disasters, Influence, law slots and strength dials, specimen requests and claiming, score.
 * Pure game rules (no DOM) so tools/balance_bot.js can play it headless.  The sim knows nothing about any of this. */
(function (G) {
  const WW = G.WW = G.WW || {};
  const ERA_LEN = 3600, TAIL = 600, ERAS = 4, START_LAWS = ['fever', 'frozen', 'night', 'evolve', 'crystal', 'hunger'], UNLOCK_ORDER = ['birth', 'spont', 'immortal', 'blood', 'mutate', 'lowgrav', 'inverse', 'stone', 'longnight', 'seas', 'bloom', 'plague'];
  const DISASTERS = ['comet', 'iceage', 'plague', 'rival'], DNAME = { comet: 'COMET', iceage: 'ICE AGE', plague: 'THE GREAT PLAGUE', rival: "A RIVAL GOD'S LAW" }, RIVAL = ['hunger', 'night', 'frozen', 'seas', 'plague'];
  const STR = [0.5, 1, 1.5, 2], SOFT = { iceage: ['fever', 'birth', 'spont'], plague: ['immortal', 'bloom'], comet: ['stone', 'crystal'], rival: [] }, WARN = 600;
  WW.SOFT = SOFT;
  WW.ERA_LEN = ERA_LEN; WW.DNAME = DNAME; WW.STRENGTHS = STR;
  function shuffle(a, r) { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = (r() * (i + 1)) | 0; [a[i], a[j]] = [a[j], a[i]]; } return a; }
  WW.dailySeed = (d) => { d = d || new Date(); return 'DAILY-' + d.toISOString().slice(0, 10); };
  /* a run: everything derives from the seed, so the Daily World is identical for everyone */
  WW.Run = function (seed, opts) {
    opts = opts || {}; const r = WW.mulberry(WW.hashSeed(seed + '#run')); this.seed = seed; this.daily = !!opts.daily; this.tutorial = !!opts.tutorial; this.pool = opts.pool || (WW.REACHABLE && WW.REACHABLE.length ? WW.REACHABLE : WW.REQUESTS.map(q => q.id));
    this.era = 0; this.eraStart = 0; this.influence = 60; this.maxInfluence = 100; this.score = 0; this.claims = []; this.finished = false; this.disasters = shuffle(DISASTERS, r); this.rivalLaw = RIVAL[(r() * RIVAL.length) | 0];
    this.unlocked = {}; START_LAWS.forEach(l => this.unlocked[l] = true); this.unlockQueue = this.tutorial ? UNLOCK_ORDER.slice() : shuffle(UNLOCK_ORDER, r); this.strength = {}; this.forced = null; this.survived = 0; this.reqRnd = r; this.log = [];
    this.requests = []; this.drawRequests(); this.pending = null; this.disasterAt = ERA_LEN;
  };
  const P = WW.Run.prototype;
  P.severity = function (w, kind) { const n = SOFT[kind].filter(id => w.law[id]).length; return Math.max(0.25, 1 - 0.35 * n); };
  P.countdown = function (w) { return this.disasterDone ? 0 : Math.max(0, this.disasterAt - w.tick); };
  P.slots = function () { return 3 + this.era; };
  P.drawRequests = function () {
    const tierMax = Math.min(3, this.era + 1), have = new Set(this.requests.map(q => q.id));
    let cand = this.pool.filter(id => !have.has(id) && WW.REQ_BY_ID[id].tier <= tierMax); cand = shuffle(cand, this.reqRnd);
    if (this.tutorial && this.era === 0) cand = ['furgraze', 'hotlover', 'nightgraze'].concat(cand);
    const want = this.requests.filter(q => !q.done).length; let add = 3 - want; if (this.era === 0) add = 3;
    for (let k = 0; k < add && cand.length; k++) { const id = cand.shift(); this.requests.push({ id, def: WW.REQ_BY_ID[id], done: false, by: null, era: this.era }); }
  };
  P.activeLaws = function (w) { return WW.LAWS.filter(l => w.law[l.id]); };
  P.costPerMin = function (w) { let c = 0; for (const l of this.activeLaws(w)) c += (WW.LAW_COST[l.id] || 2) * (this.strength[l.id] || 1); return c; };
  P.regenPerMin = () => 6;
  P.canEnable = function (w, id) { if (!this.unlocked[id]) return 'locked'; if (this.forced === id) return 'forced'; if (!w.law[id] && this.activeLaws(w).length >= this.slots()) return 'slots'; if (!w.law[id] && this.influence < 5) return 'influence'; return null; };
  P.cycleStrength = function (id, dir) { const i = Math.max(0, STR.indexOf(this.strength[id] || 1)); this.strength[id] = STR[Math.max(0, Math.min(STR.length - 1, i + dir))]; return this.strength[id]; };
  /* advance the run to world tick `tk`; returns events for the UI: {type:'era'|'disaster'|'influence-out'|'end'|'unlock', ...}. hooks.setLaw(id, on) flips a law in the sim. */
  P.update = function (w, hooks) {
    const ev = []; if (this.finished) return ev; const tk = w.tick, dt = tk - (this.lastTick || tk); this.lastTick = tk;
    if (dt > 0) {
      this.influence = Math.max(0, Math.min(this.maxInfluence, this.influence + (this.regenPerMin() - this.costPerMin(w)) * dt / 1200));
      if (this.influence <= 0 && this.activeLaws(w).length) {                           // out of Influence: the most expensive law gives out
        const l = this.activeLaws(w).filter(x => x.id !== this.forced).sort((a, b) => (WW.LAW_COST[b.id] * (this.strength[b.id] || 1)) - (WW.LAW_COST[a.id] * (this.strength[a.id] || 1)))[0];
        if (l) { hooks.setLaw(l.id, false); this.influence = 4; ev.push({ type: 'influence-out', law: l }); }
      }
    }
    if (this.pending && tk >= this.pending.at) { const p = this.pending; this.pending = null; this.eraStartNext(w, hooks, ev, p); }
    const endAt = (this.era + 1) * (ERA_LEN + (this.era > 0 ? 0 : 0)) + this.era * 0;
    if (!this.pending && !this.disasterDone && !this.warned && tk >= this.disasterAt - WARN) { this.warned = true; const kind = this.disasters[this.era]; ev.push({ type: 'warning', kind, at: this.disasterAt, soft: SOFT[kind].map(id => WW.LAW_BY_ID[id].name) }); }
    if (!this.pending && !this.disasterDone && tk >= this.disasterAt) {
      this.disasterDone = true; const type = this.disasters[this.era]; ev.push({ type: 'disaster', kind: type, era: this.era });
      if (type === 'rival') { this.forced = this.rivalLaw; if (!w.law[this.rivalLaw]) hooks.setLaw(this.rivalLaw, true); ev.push({ type: 'rival', law: WW.LAW_BY_ID[this.rivalLaw] }); } else { const sev = this.severity(w, type); ev.push({ type: 'severity', kind: type, sev }); hooks.event(type, { sev }); }
      this.pending = { at: tk + (this.era === ERAS - 1 ? TAIL : 300), disaster: type };
    }
    return ev;
  };
  P.eraStartNext = function (w, hooks, ev, p) {
    if (this.forced) { const id = this.forced; this.forced = null; hooks.setLaw(id, false); }
    const alive = w.species ? w.species.filter(s => !s.extinct && s.count >= 3 && s.parent >= 0).length : 0; if (alive > 0 || WW.totalOrgs(w) > 0) { this.survived++; }
    if (this.era === ERAS - 1) { this.finished = true; ev.push({ type: 'end', result: this.result(w) }); return; }
    this.era++; this.disasterDone = false; this.warned = false; this.disasterAt = w.tick + ERA_LEN - 300; this.eraStart = w.tick; this.influence = Math.min(this.maxInfluence, this.influence + 20);
    this.drawRequests(); const u = this.unlockQueue.shift(); if (u) { this.unlocked[u] = true; ev.push({ type: 'unlock', law: WW.LAW_BY_ID[u], why: 'era' }); }
    ev.push({ type: 'era', era: this.era, slots: this.slots() });
  };
  P.result = function (w) {
    const alive = w.species ? w.species.filter(s => !s.extinct && s.count >= 3 && s.parent >= 0).length : 0, bio = alive * 15, dis = this.survived * 50, spec = this.claims.reduce((a, c) => a + c.points, 0);
    return { specimens: this.claims.length, specimenPoints: spec, biodiversity: alive, bioPoints: bio, disasters: this.survived, disasterPoints: dis, total: spec + bio + dis, time: w.tick };
  };
  /* claim: a living species that satisfies request `q`; returns the claim or null */
  P.claim = function (w, q, s, hooks) {
    if (q.done || this.finished) return null; if (this.claims.some(c => c.species === s.id)) return null; if (!WW.matches(w, q.def).some(x => x.id === s.id)) return null;
    const left = Math.max(0, 1 - (w.tick - this.eraStart) / ERA_LEN), points = 100 + Math.round(50 * left) + Math.max(0, this.slots() - this.activeLaws(w).length) * 15 + Math.round(this.influence / 4), c = { req: q.id, species: s.id, name: s.name, points, tick: w.tick, era: this.era };
    q.done = true; q.by = s.id; this.claims.push(c); this.influence = Math.min(this.maxInfluence, this.influence + 35);
    const u = this.unlockQueue.shift(); const out = { claim: c, unlocked: null }; if (u) { this.unlocked[u] = true; out.unlocked = WW.LAW_BY_ID[u]; }
    return out;
  };
})(typeof globalThis !== 'undefined' ? globalThis : window);
