// Plays the intro demonstration in a real browser and logs when the first fire appears:  node tools/demo_test.js [shot.png]
const { chromium } = require('playwright'); const path = require('path');
(async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1440, height: 900 } }); const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.goto('file://' + path.resolve(__dirname, '..') + '/index.html?demo=1'); await p.waitForFunction(() => window.WW && WW.game && WW.game.w);
  const t0 = Date.now(); let first = -1, shot = false;
  for (let s = 0; s < 34; s++) {
    await p.waitForTimeout(1000); const r = await p.evaluate(() => ({ f: WW.game.w.ev.fireTiles, l: Object.keys(WW.game.w.law).filter(k => WW.game.w.law[k]).join('+'), tick: WW.game.w.tick, cap: document.getElementById('caption').textContent.slice(0, 30) }));
    if (first < 0 && r.f > 0) first = s + 1; if (s % 4 === 3) console.log((s + 1) + 's', JSON.stringify(r));
    if (s === 21 && process.argv[2]) { await p.screenshot({ path: process.argv[2] }); }
  }
  console.log('first fire after', first, 's; errors', errs.slice(0, 3)); await b.close();
})();
