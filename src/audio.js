/* audio.js - tiny WebAudio synth: no files. Unlocks on the first click. Sounds: law on/off, new species, claim, era sting, disaster, warning, ambient bed. */
(function (G) {
  const WW = G.WW = G.WW || {}; let ctx = null, master = null, amb = null, muted = false;
  const A = WW.audio = { get muted() { return muted; } };
  function ensure() { if (ctx) return ctx; const C = G.AudioContext || G.webkitAudioContext; if (!C) return null; try { ctx = new C(); master = ctx.createGain(); master.gain.value = muted ? 0 : 0.5; master.connect(ctx.destination); } catch (e) { ctx = null; } return ctx; }
  A.unlock = () => { const c = ensure(); if (c && c.state === 'suspended') c.resume(); if (c && !amb) bed(); };
  A.mute = m => { muted = m; if (master) master.gain.value = m ? 0 : 0.5; };
  function tone(f, t0, dur, type, vol, f2) { const c = ensure(); if (!c || muted) return; const o = c.createOscillator(), g = c.createGain(), t = c.currentTime + t0; o.type = type || 'square'; o.frequency.setValueAtTime(f, t); if (f2) o.frequency.exponentialRampToValueAtTime(f2, t + dur); g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(vol || 0.15, t + 0.01); g.gain.exponentialRampToValueAtTime(0.0001, t + dur); o.connect(g); g.connect(master); o.start(t); o.stop(t + dur + 0.05); }
  function noise(dur, vol, fc) { const c = ensure(); if (!c || muted) return; const n = c.sampleRate * dur | 0, b = c.createBuffer(1, n, c.sampleRate), d = b.getChannelData(0); for (let i = 0; i < n; i++) d[i] = (Math.random() * 2 - 1) * (1 - i / n); const s = c.createBufferSource(); s.buffer = b; const f = c.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = fc || 800; const g = c.createGain(); g.gain.value = vol || 0.2; s.connect(f); f.connect(g); g.connect(master); s.start(); }
  function bed() { const c = ensure(); if (!c) return; amb = true; const o1 = c.createOscillator(), o2 = c.createOscillator(), g = c.createGain(), f = c.createBiquadFilter(); o1.type = 'sawtooth'; o2.type = 'sawtooth'; o1.frequency.value = 55; o2.frequency.value = 55.7; f.type = 'lowpass'; f.frequency.value = 180; g.gain.value = 0.035; o1.connect(f); o2.connect(f); f.connect(g); g.connect(master); o1.start(); o2.start(); A.bedF = f; }
  A.lawOn = () => { tone(330, 0, .12, 'triangle', .16, 660); tone(660, .08, .18, 'sine', .1); };
  A.lawOff = () => { tone(440, 0, .15, 'triangle', .14, 180); };
  A.species = () => { [523, 659, 784, 1047].forEach((f, i) => tone(f, i * .09, .22, 'square', .09)); };
  A.claim = () => { [392, 523, 659, 784, 1047].forEach((f, i) => tone(f, i * .08, .3, 'triangle', .14)); noise(.25, .05, 3000); };
  A.era = () => { [196, 262, 330].forEach((f, i) => tone(f, i * .18, .7, 'sawtooth', .09)); tone(98, 0, 1.2, 'sine', .2); };
  A.disaster = () => { tone(70, 0, 1.4, 'sawtooth', .22, 35); noise(1.2, .3, 400); };
  A.warn = () => { tone(220, 0, .12, 'square', .1); tone(220, .2, .12, 'square', .1); };
  A.click = () => tone(880, 0, .04, 'square', .05);
  A.deny = () => tone(150, 0, .14, 'square', .1, 100);
  A.setNight = n => { if (A.bedF && ctx) A.bedF.frequency.setTargetAtTime(n ? 110 : 220, ctx.currentTime, 1.5); };
  addEventListener('pointerdown', () => A.unlock(), { once: false });
})(typeof globalThis !== 'undefined' ? globalThis : window);
