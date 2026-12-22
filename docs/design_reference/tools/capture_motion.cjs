// Records slow-motion filmstrips of the key animations of the TSX prototype (dark theme).
// Env: APP_URL, OUT_DIR. Uses CDP Animation.setPlaybackRate so CSS animations, transitions and
// View Transitions run at 10% speed; frames are labelled with ANIMATION time (ms = real elapsed * rate).
let pw; try { pw = require('playwright-core'); } catch (e) { pw = require('playwright'); }
const { chromium } = pw; const fs = require('fs'); const path = require('path');
const OUT = process.env.OUT_DIR; const URL = process.env.APP_URL; const RATE = 0.1;
const PHONE = 'div.relative.overflow-hidden.bg-canvas';
fs.mkdirSync(OUT, { recursive: true });
async function launch() {
  for (const ch of ['chrome', 'msedge']) { try { return await chromium.launch({ channel: ch }); } catch (e) {} }
  return await chromium.launch();
}
async function film(p, cdp, name, action, ms = 700) {
  const dir = path.join(OUT, name); fs.rmSync(dir, { recursive: true, force: true }); fs.mkdirSync(dir, { recursive: true });
  await cdp.send('Animation.setPlaybackRate', { playbackRate: RATE });
  const t0 = Date.now(); const frames = [];
  const act = action();                     // starts the animation (not awaited so we can shoot during it)
  let i = 0;
  while (true) {
    const t = Math.round((Date.now() - t0) * RATE);
    if (t > ms) break;
    const f = `${String(i).padStart(3, '0')}_${String(t).padStart(4, '0')}ms.png`;
    await p.locator(PHONE).screenshot({ path: path.join(dir, f), animations: 'allow', scale: 'css' });
    frames.push({ f, t }); i++;
  }
  await act.catch(() => {});
  await cdp.send('Animation.setPlaybackRate', { playbackRate: 1 });
  await p.waitForTimeout(800);
  // contact sheet: pick ~10 frames evenly by animation time
  const want = [0, 40, 80, 120, 160, 200, 260, 320, 400, 500, 600]; const pick = [];
  for (const w of want) { const best = frames.reduce((a, b) => Math.abs(b.t - w) < Math.abs(a.t - w) ? b : a, frames[0]); if (!pick.includes(best)) pick.push(best); }
  const html = `<body style="margin:0;background:#222;display:flex;gap:6px;padding:6px;font:12px sans-serif;color:#fff">${pick.map(x => `<div><div style="padding:2px 0">${x.t} ms</div><img src="file://${path.resolve(dir, x.f)}" style="width:196px;height:426px;display:block"></div>`).join('')}</body>`;
  const sheet = await p.context().newPage(); await sheet.setViewportSize({ width: 6 + pick.length * 202, height: 470 });
  fs.writeFileSync(path.join(dir, 'sheet.html'), html); await sheet.goto('file://' + path.resolve(dir, 'sheet.html')); await sheet.waitForTimeout(300);
  await sheet.screenshot({ path: path.join(OUT, `${name}_filmstrip.png`) }); await sheet.close();
  fs.writeFileSync(path.join(OUT, `${name}_frames.json`), JSON.stringify(frames));
  return frames.length;
}
(async () => {
  const b = await launch();
  const ctx = await b.newContext({ viewport: { width: 1280, height: 852 }, colorScheme: 'dark', deviceScaleFactor: 1, reducedMotion: 'no-preference' });
  const p = await ctx.newPage(); const cdp = await ctx.newCDPSession(p); await cdp.send('Animation.enable');
  await p.goto(URL, { waitUntil: 'networkidle' }); await p.evaluate(() => localStorage.setItem('koshya-theme', 'dark')); await p.reload({ waitUntil: 'networkidle' });
  await p.waitForTimeout(3600); await p.getByText('Skip', { exact: true }).click(); await p.waitForTimeout(900);
  await p.getByRole('button', { name: 'Get started' }).click(); await p.waitForTimeout(1500);
  const click = (n) => () => p.getByRole('button', n).click();
  const log = [];
  log.push(['tab_home_to_activity', await film(p, cdp, 'tab_home_to_activity', click({ name: 'Activity', exact: true }))]);
  await p.waitForTimeout(1500);
  log.push(['tab_activity_to_home', await film(p, cdp, 'tab_activity_to_home', click({ name: 'Home', exact: true }))]);
  await p.waitForTimeout(1500);
  log.push(['sheet_open', await film(p, cdp, 'sheet_open', click({ name: 'Add transaction' }))]);
  await p.waitForTimeout(1200);
  log.push(['sheet_close', await film(p, cdp, 'sheet_close', click({ name: 'Close' }))]);
  await p.waitForTimeout(1200);
  await p.getByRole('button', { name: 'Activity', exact: true }).click(); await p.waitForTimeout(1500);
  log.push(['push_detail', await film(p, cdp, 'push_detail', () => p.locator(PHONE).locator('button').filter({ hasText: '₹' }).first().click())]);
  await p.waitForTimeout(1500);
  log.push(['back_from_detail', await film(p, cdp, 'back_from_detail', click({ name: 'Back' }))]);
  await p.waitForTimeout(1500);
  log.push(['segmented_all_to_spent', await film(p, cdp, 'segmented_all_to_spent', () => p.locator(PHONE).getByRole('button', { name: 'Spent', exact: true }).click(), 500)]);
  console.log(JSON.stringify(log)); await b.close();
})().catch(e => { console.error('FAIL', e.message); process.exit(1); });
