const { chromium } = require('playwright-core');
const fs = require('fs');
const OUT = process.env.OUT_DIR; fs.mkdirSync(OUT + '/png', { recursive: true }); fs.mkdirSync(OUT + '/spec', { recursive: true });
const PHONE = 'div.relative.overflow-hidden.bg-canvas';
async function dump(p, name) {
  const data = await p.evaluate((sel) => {
    const root = document.querySelector(sel); const r0 = root.getBoundingClientRect(); const rows = [];
    const walk = (el, depth) => {
      const cs = getComputedStyle(el); const r = el.getBoundingClientRect();
      if (r.width < 0.5 || r.height < 0.5 || cs.display === 'none' || cs.visibility === 'hidden') return;
      const own = [...el.childNodes].filter(n => n.nodeType === 3).map(n => n.textContent.trim()).filter(Boolean).join(' ');
      const bg = cs.backgroundColor, bgi = cs.backgroundImage;
      const hasBox = (bg && bg !== 'rgba(0, 0, 0, 0)') || bgi !== 'none' || cs.boxShadow !== 'none' || parseFloat(cs.borderTopWidth) > 0 || cs.backdropFilter !== 'none';
      if (own || hasBox || el.tagName === 'svg' || el.tagName === 'INPUT') {
        const o = { d: depth, tag: el.tagName.toLowerCase(), cls: (el.getAttribute('class') || '').slice(0, 140), text: own.slice(0, 60),
          x: +(r.left - r0.left).toFixed(1), y: +(r.top - r0.top).toFixed(1), w: +r.width.toFixed(1), h: +r.height.toFixed(1) };
        if (own || el.tagName === 'INPUT') Object.assign(o, { font: cs.fontFamily.split(',')[0].replace(/"/g, ''), size: cs.fontSize, weight: cs.fontWeight, lh: cs.lineHeight, ls: cs.letterSpacing, color: cs.color });
        if (bg !== 'rgba(0, 0, 0, 0)') o.bg = bg; if (bgi !== 'none') o.bgImage = bgi.slice(0, 400);
        if (cs.borderRadius !== '0px') o.radius = cs.borderRadius; if (cs.boxShadow !== 'none') o.shadow = cs.boxShadow.slice(0, 400);
        if (parseFloat(cs.borderTopWidth) > 0) o.border = cs.borderTopWidth + ' ' + cs.borderTopStyle + ' ' + cs.borderTopColor;
        if (cs.backdropFilter !== 'none') o.backdrop = cs.backdropFilter; if (cs.opacity !== '1') o.opacity = cs.opacity;
        if (cs.paddingTop !== '0px' || cs.paddingLeft !== '0px') o.pad = [cs.paddingTop, cs.paddingRight, cs.paddingBottom, cs.paddingLeft].join(' ');
        rows.push(o);
      }
      for (const c of el.children) walk(c, depth + 1);
    };
    walk(root, 0); return rows;
  }, PHONE);
  fs.writeFileSync(`${OUT}/spec/${name}.json`, JSON.stringify(data, null, 0));
}
async function shot(p, name) {
  await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(1100);
  await p.locator(PHONE).screenshot({ path: `${OUT}/png/${name}.png` });
  await dump(p, name);
}
(async () => {
  let b; for (const ch of ['chrome', 'msedge']) { try { b = await chromium.launch({ channel: ch }); break; } catch (e) { console.log('no', ch); } } if (!b) throw new Error('No Chrome or Edge found');
  for (const scheme of ['dark', 'light']) {
    const ctx = await b.newContext({ viewport: { width: 1280, height: 852 }, colorScheme: scheme, deviceScaleFactor: 2.75 });
    const p = await ctx.newPage();
    p.on('pageerror', e => console.log('PAGEERR', e.message));
    await p.goto(process.env.APP_URL, { waitUntil: 'networkidle' });
    await p.evaluate((s) => localStorage.setItem('koshya-theme', s), scheme); await p.reload({ waitUntil: 'networkidle' });
    const S = scheme;
    await p.waitForTimeout(300); await shot(p, `${S}_00_splash`);
    await p.waitForTimeout(2800); await shot(p, `${S}_01_onboarding`);
    await p.getByText('Skip', { exact: true }).click(); await shot(p, `${S}_02_profile`);
    await p.getByRole('button', { name: 'Get started' }).click(); await shot(p, `${S}_03_home`);
    await p.getByRole('button', { name: 'Activity', exact: true }).click(); await p.waitForTimeout(900); await shot(p, `${S}_04_activity`);
    await p.getByRole('button', { name: 'Insights', exact: true }).click(); await shot(p, `${S}_05_insights`);
    await p.getByRole('button', { name: 'More', exact: true }).click(); await shot(p, `${S}_06_more`);
    for (const st of ['B', 'A', 'C']) { await p.getByRole('button', { name: st, exact: true }).click(); await shot(p, `${S}_07_add_sheet_${st}`); await p.getByRole('button', { name: 'Close' }).click(); await p.waitForTimeout(500); }
    await p.getByRole('button', { name: 'Add transaction' }).click(); await p.waitForTimeout(700);
    for (const k of ['4', '5', '0']) await p.getByRole('button', { name: k, exact: true }).click();
    await shot(p, `${S}_08_add_sheet_amount`);
    await p.getByRole('button', { name: 'Close' }).click(); await p.waitForTimeout(500);
    await p.getByRole('button', { name: 'Activity', exact: true }).click(); await p.waitForTimeout(900);
    await p.locator(PHONE).locator('button').filter({ hasText: '₹' }).first().click(); await shot(p, `${S}_09_detail`);
    await p.getByRole('button', { name: 'Back' }).click(); await p.waitForTimeout(500);
    await p.getByRole('button', { name: 'Home', exact: true }).click(); await p.waitForTimeout(600);
    const rev = p.getByText('to review'); if (await rev.count()) { await rev.first().click(); await shot(p, `${S}_10_review`); await p.getByRole('button', { name: 'Back' }).click(); await p.waitForTimeout(400); }
    await p.getByRole('button', { name: 'More', exact: true }).click(); await p.waitForTimeout(500);
    const cat = p.getByText('Categories', { exact: true }); if (await cat.count()) { await cat.first().click(); await shot(p, `${S}_11_categories`); }
    await ctx.close();
  }
  await b.close();
})().catch(e => { console.error('FAIL', e.message); process.exit(1); });
