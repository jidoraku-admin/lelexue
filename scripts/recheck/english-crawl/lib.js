const { chromium } = require('playwright');
const path = require('path'), fs = require('fs');
const WEB = '/tmp/hub_build2';
async function open(vw, vh) {
  const browser = await chromium.launch();
  const ctx = await browser.newContext({ viewport: { width: vw, height: vh }, deviceScaleFactor: 1 });
  await ctx.route('**/*', async (route) => {
    const u = new URL(route.request().url());
    if (u.hostname.includes('gstatic.com') && u.pathname.includes('canvaskit')) {
      const f = path.join(WEB, 'canvaskit', path.basename(u.pathname));
      if (fs.existsSync(f)) return route.fulfill({ path: f, contentType: f.endsWith('.wasm') ? 'application/wasm' : 'application/javascript' });
    }
    if (u.hostname === 'localhost') return route.continue();
    return route.abort();
  });
  const page = await ctx.newPage();
  const log = { bad: [], audio: [], errors: [] };
  page.on('response', (r) => {
    const u = r.url();
    if (!u.startsWith('http://localhost')) return;
    if (/audio\//.test(u)) log.audio.push([r.status(), decodeURIComponent(u.split('/audio/')[1] || u)]);
    if (r.status() >= 400 && !/favicon|\.map$/.test(u)) log.bad.push([r.status(), decodeURIComponent(u.replace('http://localhost:8099',''))]);
  });
  page.on('console', (m) => { if (m.type() === 'error') log.errors.push(m.text().slice(0, 200)); });
  page.on('pageerror', (e) => log.errors.push('pageerror ' + String(e).slice(0, 200)));
  return { browser, ctx, page, log };
}
async function boot(page) {
  await page.goto('http://localhost:8099/', { waitUntil: 'load' });
  await page.waitForTimeout(4500);
  await page.evaluate(() => { const p = document.querySelector('flt-semantics-placeholder'); if (p) p.click(); });
  await page.waitForTimeout(1000);
}
async function nodes(page) {
  return await page.evaluate(() => {
    const out = [];
    document.querySelectorAll('flt-semantics').forEach((n, i) => {
      if (n.querySelector('flt-semantics')) return; // 只取叶子
      const r = n.getBoundingClientRect();
      if (r.width < 2 || r.height < 2) return;
      const role = n.getAttribute('role');
      const label = (n.getAttribute('aria-label') || n.innerText || '').trim().replace(/\s+/g, ' ').slice(0, 60);
      const clickable = role === 'button' || role === 'link' || n.hasAttribute('flt-tappable') || role === 'tab' || role === 'checkbox' || role === 'radio' || role === 'switch';
      if (label || clickable) out.push({ i, role, label, clickable, x: r.x, y: r.y, w: r.width, h: r.height });
    });
    return out;
  });
}
module.exports = { open, boot, nodes };
