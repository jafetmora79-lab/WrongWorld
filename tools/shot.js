// node tools/shot.js out.png "js to run in page before the shot" [settleMs] [w h]
const { chromium } = require('playwright'); const path = require('path');
(async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: +process.argv[5] || 1440, height: +process.argv[6] || 900 } }); const errs = [];
  p.on('pageerror', e => errs.push(e.message)); p.on('console', m => { if (m.type() === 'error') errs.push(m.text()); });
  await p.goto('file://' + path.resolve(__dirname, '..') + '/index.html'); await p.waitForFunction(() => window.WW && WW.game && WW.game.w);
  await p.evaluate(() => { document.getElementById('intro').classList.add('hide'); });
  if (process.argv[3]) await p.evaluate(process.argv[3]);
  await p.waitForTimeout(+process.argv[4] || 500); await p.screenshot({ path: process.argv[2] }); console.log('errors', errs.slice(0, 5)); await b.close();
})();
