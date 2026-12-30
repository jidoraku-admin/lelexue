const { open, boot, nodes } = require('./lib.js');
const fs = require('fs');
const VW = +process.argv[2], VH = +process.argv[3], TAG = process.argv[4], MAXPAGES = +(process.argv[5] || 120), WORKERS = +(process.argv[6] || 3);
const OUT = `/tmp/crawl/out_${TAG}`; fs.mkdirSync(OUT, { recursive: true });
const SKIP = /退出|关闭游戏|登录|注册|退出登录|删除|清除|重置|家长|ParentLogin|隐私|协议/;
const SOUNDY = /听|读|发音|播放|喇叭|慢|重听|声音|点读|跟读/;
const norm = (s) => s.replace(/\d+/g, '#');
const sigOf = (ns) => ns.filter((n) => n.clickable || (n.label && n.y < 140)).slice(0, 14).map((n) => (n.clickable ? '[' : '') + norm(n.label)).join('|');
const visited = new Map(); // kind -> count
const findings = []; const pages = [];
const queue = [[]]; const seenPath = new Set();
async function replay(page, p) {
  await boot(page);
  for (const step of p) {
    const ns = await nodes(page);
    const cands = ns.filter((n) => n.clickable && n.label === step.label);
    const n = cands[step.nth || 0];
    if (!n) return false;
    await page.mouse.click(n.x + n.w / 2, n.y + n.h / 2);
    await page.waitForTimeout(2200);
  }
  return true;
}
let active = 0;
async function worker(id) {
  const { browser, page, log } = await open(VW, VH);
  while (pages.length < MAXPAGES) {
    const p = queue.shift();
    if (!p) { if (active === 0) break; await new Promise((r) => setTimeout(r, 3000)); continue; }
    active++;
    try {
    let ok = false;
    try { ok = await replay(page, p); } catch (e) { findings.push({ path: p.map(x=>x.label), type: 'replay-error', msg: String(e).slice(0,120) }); continue; }
    if (!ok) { findings.push({ path: p.map(x=>x.label), type: 'replay-miss' }); continue; }
    const ns = await nodes(page);
    const sig = sigOf(ns);
    const kind = norm(sig).slice(0, 120);
    const cnt = visited.get(kind) || 0;
    if (cnt >= 2) continue;
    visited.set(kind, cnt + 1);
    const name = String(pages.length).padStart(3, '0');
    await page.screenshot({ path: `${OUT}/${name}.png` });
    const click = ns.filter((n) => n.clickable);
    const rec = { name, path: p.map((x) => x.label), n_clickable: click.length, top: ns.slice(0, 4).map(n=>n.label) };
    pages.push(rec);
    for (const n of click) {
      if (n.x < -2 || n.x + n.w > VW + 2 || n.y + n.h > VH + 400 && false) findings.push({ page: name, path: rec.path, type: 'offscreen-x', label: n.label, rect: [n.x, n.y, n.w, n.h].map(Math.round) });
      if (n.y >= VH - 1) findings.push({ page: name, path: rec.path, type: 'below-fold', label: n.label, y: Math.round(n.y) });
      if ((n.w < 36 || n.h < 36) && n.y < VH) findings.push({ page: name, path: rec.path, type: 'small-target', label: n.label, rect: [n.w, n.h].map(Math.round) });
    }
    // 逐个点按钮
    const seenLabel = {};
    for (const n of click) {
      if (SKIP.test(n.label) || !n.label) continue;
      if (p.length === 0 && !/^英语/.test(n.label)) continue; // 只走英语
      const nth = seenLabel[n.label] = (seenLabel[n.label] === undefined ? 0 : seenLabel[n.label] + 1);
      if (n.y >= VH - 1 || n.x < 0 || n.x + n.w > VW + 2) continue; // 屏外的点不到，已记录
      const a0 = log.audio.length, b0 = log.bad.length, e0 = log.errors.length;
      await page.mouse.click(n.x + n.w / 2, n.y + n.h / 2);
      await page.waitForTimeout(1300);
      const aud = log.audio.slice(a0), bad = log.bad.slice(b0), err = log.errors.slice(e0);
      for (const b of bad) findings.push({ page: name, path: rec.path, type: 'http-' + b[0], label: n.label, url: b[1] });
      for (const e of err) findings.push({ page: name, path: rec.path, type: 'console-error', label: n.label, msg: e });
      if (SOUNDY.test(n.label) && aud.length === 0) findings.push({ page: name, path: rec.path, type: 'silent-sound-button', label: n.label });
      for (const a of aud) if (a[0] >= 400) findings.push({ page: name, path: rec.path, type: 'audio-' + a[0], label: n.label, url: a[1] });
      const ns2 = await nodes(page);
      const sig2 = sigOf(ns2);
      if (norm(sig2) !== norm(sig)) {
        const np = [...p, { label: n.label, nth }];
        const key = np.map((x) => x.label + x.nth).join('>');
        const isBack = /^Back$|^返回|^回到|^退出/.test(n.label);
        if (!isBack && !seenPath.has(key) && np.length <= 7) { seenPath.add(key); queue.push(np); }
        // 回到本页：重新进入
        const ok2 = await replay(page, p).catch(() => false);
        if (!ok2) break;
      }
    }
    fs.writeFileSync(`${OUT}/report.json`, JSON.stringify({ pages, findings, queue: queue.length }, null, 1));
    } finally { active--; }
  }
  await browser.close();
}
(async () => {
  await Promise.all(Array.from({ length: WORKERS }, (_, i) => worker(i)));
  fs.writeFileSync(`${OUT}/report.json`, JSON.stringify({ pages, findings, queue: queue.length, done: true }, null, 1));
  console.log('done pages', pages.length, 'findings', findings.length);
})();
