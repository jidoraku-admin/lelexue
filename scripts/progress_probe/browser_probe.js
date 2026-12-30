// 浏览器实构建版探针：注入自造 localStorage，打开 hub，读首页与各科入口语义文字。
const { chromium } = require('playwright');
const http = require('http'), fs = require('fs'), path = require('path');
const [,, dirArg, fixture, out] = process.argv;
const dir = path.resolve(dirArg);
const mime = {'.html':'text/html','.js':'text/javascript','.json':'application/json','.wasm':'application/wasm','.png':'image/png','.otf':'font/otf','.ttf':'font/ttf'};
const srv = http.createServer((q, r) => {
  let p = decodeURIComponent(q.url.split('?')[0]); if (p.endsWith('/')) p += 'index.html';
  const f = path.resolve(path.join(dir, p));
  const rel = path.relative(dir, f);   // Windows 盘符/斜杠不同时 startsWith 会全部误判 404，改用相对路径判断
  if (rel.startsWith('..') || path.isAbsolute(rel) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.writeHead(404); return r.end(); }
  r.writeHead(200, {'content-type': mime[path.extname(f)] || 'application/octet-stream'}); fs.createReadStream(f).pipe(r);
});
(async () => {
  await new Promise(ok => srv.listen(0, ok));
  const port = srv.address().port, base = `http://localhost:${port}/`;
  const fx = JSON.parse(fs.readFileSync(fixture, 'utf8'));
  const store = {};
  for (const [k, v] of Object.entries(fx.progress)) store['flutter.lelexue.progress.' + k] = JSON.stringify(v);
  for (const [k, v] of Object.entries(fx.prefs)) store['flutter.' + k] = JSON.stringify(v);
  const browser = await chromium.launch({args: ['--no-sandbox']});
  const ctx = await browser.newContext({viewport: {width: 1000, height: 900}});
  await ctx.route(/^https?:\/\/(?!localhost)/, r => r.abort());
  const page = await ctx.newPage();
  const errors = []; page.on('pageerror', e => errors.push(String(e)));
  const res = {};
  await page.addInitScript(s => { if (!localStorage.getItem('__seeded')) { for (const [k, v] of Object.entries(s)) localStorage.setItem(k, v); localStorage.setItem('__seeded', '1'); } }, store);
  await page.goto(base, {waitUntil: 'load'});
  await page.waitForTimeout(8000);
  async function texts() {
    await page.evaluate(() => { const p = document.querySelector('flt-semantics-placeholder'); if (p) p.click(); });
    await page.waitForTimeout(1500);
    return await page.evaluate(() => [...document.querySelectorAll('flt-semantics')].map(e => (e.getAttribute('aria-label') || e.innerText || '').trim()).filter(Boolean));
  }
  res.home = await texts();
  res.localStorageKeys = await page.evaluate(() => Object.keys(localStorage).filter(k => k !== '__seeded').sort());
  res.subjects = {};
  for (const name of ['英语','数学','语文','物理','化学']) {
    await page.goto(base, {waitUntil: 'load'}); await page.waitForTimeout(6000);
    await texts();
    const pos = {'英语':[186,306],'数学':[500,306],'语文':[812,306],'物理':[186,468],'化学':[500,468]}[name];
    await page.mouse.click(pos[0], pos[1]); const clicked = true;
    await page.waitForTimeout(9000);
    const t = await texts();
    res.subjects[name] = {clicked, texts: [...new Set(t)]};
    await page.screenshot({path: out.replace(/\.json$/, `_${name}.png`)});
  }
  res.errors = errors;
  res.opened = res.home.length >= 3 && Object.values(res.subjects).every(v => v.texts.length >= 1) && res.localStorageKeys.length > 0;
  if (!res.opened) console.error('页面没有正常打开（首页没有「我的科目」或某科入口页无内容），结果无效');
  fs.writeFileSync(out, JSON.stringify(res, null, 1));
  await page.screenshot({path: out.replace(/\.json$/, '.png')});
  await browser.close(); srv.close();
  if (!res.opened) process.exit(1);
})();
