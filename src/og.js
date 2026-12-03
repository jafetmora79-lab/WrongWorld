/* og.js - OpenGame SDK wrapper (global OpenGame.og, injected by the platform). Every call is guarded and never throws, so the game runs anywhere. */
(function (G) {
  const WW = G.WW = G.WW || {}; const og = WW.og = { ready: false, name: '', sdk: null, unlocked: {} };
  const sdk = () => (G.OpenGame && G.OpenGame.og) || null;
  og.init = function () {
    const s = sdk(); if (!s) return; og.sdk = s;
    try { Promise.race([s.init(), new Promise(r => setTimeout(r, 4000))]).then(() => { og.ready = true; try { og.name = s.player.handle || ''; s.player.onChange(p => { og.name = (p && p.handle) || ''; if (og.onName) og.onName(og.name); }); s.onPause && s.onPause(p => { if (og.onPause) og.onPause(p); }); s.audio && s.audio.onHostMute && s.audio.onHostMute(m => WW.audio && WW.audio.mute(m)); } catch (e) { } try { s.ready(); } catch (e) { } if (og.onName) og.onName(og.name); }).catch(() => { }); } catch (e) { }
  };
  og.submit = (key, score, opt) => { try { const s = og.sdk; if (s) Promise.resolve(s.leaderboard(key).submit(Math.round(score), opt)).catch(() => { }); } catch (e) { } };
  og.achieve = id => { if (og.unlocked[id]) return; og.unlocked[id] = true; try { const s = og.sdk; if (s) Promise.resolve(s.achievements.unlock(id)).catch(() => { }); } catch (e) { } };
  og.event = (name, props) => { try { if (og.sdk) og.sdk.track(name, props); } catch (e) { } };
})(typeof globalThis !== 'undefined' ? globalThis : window);
