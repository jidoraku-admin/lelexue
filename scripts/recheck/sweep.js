// 最后一轮复查·全站浏览器扫描（可重复跑）。
// 用法：node sweep.js <hub web 构建目录> <输出目录> [--viewport 1905x840|360x640] [--budget 150]
// 做法：本地起静态服务 + 模拟身份/数据平台（同源 /api/...），预置学生会话（不碰真实账号），
//       打开 hub，开语义树，深度优先逐个点按钮，每个新页面记录：文字、截图、
//       资源 404/非 200、外部请求、控制台错误、声音播放结果、版面异常（横向溢出、点按目标过小）。
//       需要人看的在报告「人工项」里列出。输出 report.json 与 report.md。
// 需要 flutter 构建产物（release，不带开发用户）与 node + playwright；只用自造数据。
const { chromium } = require('playwright');
const http = require('http'), fs = require('fs'), path = require('path');
const args = process.argv.slice(2);
const dir = path.resolve(args[0]), outDir = path.resolve(args[1]);
const opt = (n, d) => { const i = args.indexOf(n); return i >= 0 ? args[i + 1] : d; };
const [VW, VH] = opt('--viewport', '1905x840').split('x').map(Number);
const BUDGET = Number(opt('--budget', 150));
const MAXDEPTH = Number(opt('--depth', 4));
const ONLY = opt('--only', '');   // 英语|数学|语文|物理|化学|home（首页其余按钮）；空=全部
const SUBJ = /^(英语|数学|语文|物理|化学)/;
fs.mkdirSync(outDir, { recursive: true });
const SKIP = /退出登录|登出|删除|注销|清除|重置|家长登录|学生登录/;
const SOUND = /朗读|慢读|听一听|听单词|听音|听读|播放|读音|发音|读一读|跟读|试听|再听|听$|^听|喇叭|声音|配音|讲解语音|🔊/;
const BACK = /^(退出|返回|Back|关闭)/;
const mime = {'.html':'text/html','.js':'text/javascript','.json':'application/json','.wasm':'application/wasm','.png':'image/png','.otf':'font/otf','.ttf':'font/ttf','.mp3':'audio/mpeg','.wav':'audio/wav','.mp4':'video/mp4','.jpg':'image/jpeg','.svg':'image/svg+xml'};
const mockLog = [];
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0];
  if (u.startsWith('/api/')) {
    mockLog.push(q.method + ' ' + u);
    const j = (o, c = 200) => { r.writeHead(c, {'content-type': 'application/json'}); r.end(JSON.stringify(o)); };
    if (u.endsWith('/sessions/refresh') || u.endsWith('/login'))
      return j({ userId: 's-qa', kind: 'STUDENT', sessionToken: 'qa-token', expiresAt: '2099-01-01T00:00:00Z', stage: null });
    if (u.includes('/students/') && u.endsWith('/deleted')) return j({ deleted: false });
    if (u.endsWith('/mastery/summary')) return j({ subjects: {} });
    if (u.endsWith('/sessions/logout') || u.endsWith('/feedback')) return j({ ok: true });
    return j({}, 404);
  }
  let p = decodeURIComponent(u); if (p.endsWith('/')) p += 'index.html';
  const f = path.join(dir, p);
  if (path.relative(dir, f).startsWith('..') || path.isAbsolute(path.relative(dir, f)) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.writeHead(404); return r.end(); }
  r.writeHead(200, {'content-type': mime[path.extname(f)] || 'application/octet-stream'}); fs.createReadStream(f).pipe(r);
});

const clicked = new Set();
const states = [];          // 每个页面一条
const seen = new Set();
let rec;                    // 当前页面的采集容器
(async () => {
  await new Promise(ok => srv.listen(0, ok));
  const base = `http://localhost:${srv.address().port}/`;
  const browser = await chromium.launch({ args: ['--no-sandbox', '--autoplay-policy=no-user-gesture-required'] });
  const ctx = await browser.newContext({ viewport: { width: VW, height: VH } });
  await ctx.addInitScript(() => {
    localStorage.setItem('flutter.lelexue.session.token', JSON.stringify('qa-token'));
    localStorage.setItem('flutter.lelexue.session.userId', JSON.stringify('s-qa'));
    localStorage.setItem('flutter.lelexue.session.expiresAt', JSON.stringify('2099-01-01T00:00:00Z'));
    window.__audio = [];
    const play = HTMLMediaElement.prototype.play;
    HTMLMediaElement.prototype.play = function () {
      const rec = { src: this.currentSrc || this.src, tag: this.tagName, ok: null };
      window.__audio.push(rec);
      let p; try { p = play.apply(this, arguments); } catch (e) { rec.ok = false; rec.err = String(e); return Promise.reject(e); }
      Promise.resolve(p).then(() => { rec.ok = true; }, e => { rec.ok = false; rec.err = String(e); });
      return p;
    };
    if (window.speechSynthesis) { const sp = speechSynthesis.speak.bind(speechSynthesis); speechSynthesis.speak = u => { window.__audio.push({ src: 'speechSynthesis:' + (u && u.text || '').slice(0, 20), tag: 'TTS', ok: true }); return sp(u); }; }
    if (window.AudioBufferSourceNode) { const st = AudioBufferSourceNode.prototype.start; AudioBufferSourceNode.prototype.start = function () { window.__audio.push({ src: 'webaudio-buffer', tag: 'WEBAUDIO', ok: true }); return st.apply(this, arguments); }; }
    document.addEventListener('error', e => { const t = e.target; if (t && t.tagName && /AUDIO|VIDEO/.test(t.tagName)) window.__audio.push({ src: t.currentSrc || t.src, tag: t.tagName, ok: false, err: 'media error ' + (t.error && t.error.code) }); }, true);
  });
  await ctx.route(/^https?:\/\/(?!localhost)/, r => { if (rec) rec.external.push(r.request().url()); r.abort(); });
  const page = await ctx.newPage();
  const fresh = () => ({ failed: [], external: [], console: [], pageErrors: [] });
  rec = fresh();
  page.on('response', r => { const s = r.status(); if (s >= 400 && !r.url().includes('/api/')) rec.failed.push(s + ' ' + r.url().replace(base, '/')); });
  page.on('console', m => { if (['error', 'warning'].includes(m.type())) rec.console.push(m.type() + ': ' + m.text().slice(0, 200)); });
  page.on('pageerror', e => rec.pageErrors.push(String(e).slice(0, 200)));

  const sem = async () => {
    await page.evaluate(() => { const p = document.querySelector('flt-semantics-placeholder'); if (p) p.click(); });
    await page.waitForTimeout(700);
  };
  const buttons = () => page.evaluate(() => [...document.querySelectorAll('flt-semantics[role=button]')].map(e => {
    const r = e.getBoundingClientRect();
    return { label: (e.getAttribute('aria-label') || e.innerText || '').trim().split('\n')[0].slice(0, 40), x: r.x, y: r.y, w: r.width, h: r.height };
  }).filter(b => b.w > 0 && b.h > 0));
  const texts = () => page.evaluate(() => [...new Set([...document.querySelectorAll('flt-semantics')].map(e => (e.getAttribute('aria-label') || e.innerText || '').trim()).filter(Boolean))]);
  const layout = (btns, vw) => {
    const flags = [];
    for (const b of btns) {
      if (b.x + b.w > vw + 2 || b.x < -2) flags.push(`横向溢出：${b.label} (x=${Math.round(b.x)}, w=${Math.round(b.w)})`);
      if ((b.w < 28 || b.h < 28) && b.label) flags.push(`点按目标过小：${b.label} (${Math.round(b.w)}×${Math.round(b.h)})`);
    }
    return flags;
  };
  async function load() {
    rec = fresh();
    await page.goto(base, { waitUntil: 'load' });
    await page.waitForTimeout(4000);
    await sem();
  }
  async function clickAt(b) { await page.mouse.click(b.x + b.w / 2, b.y + b.h / 2); await page.waitForTimeout(1200); await sem(); }
  async function replay(trail) {
    await load();
    for (const t of trail) {
      const bs = await buttons();
      const b = bs.find(x => x.label === t.label && (t.n === undefined || true));
      if (!b) return false;
      await clickAt(b);
    }
    return true;
  }
  async function snapshot(trail, title) {
    await page.waitForTimeout(700);
    const [tx, bs, audio] = await Promise.all([texts(), buttons(), page.evaluate(() => window.__audio.splice(0))]);
    const key = tx.join('|').slice(0, 600);
    const idx = states.length;
    const s = { id: idx, trail: trail.map(t => t.label), texts: tx.filter(t => !t.includes('\n')).slice(0, 60), buttons: bs.map(b => b.label),
      failed: [...new Set(rec.failed)], external: [...new Set(rec.external)], console: [...new Set(rec.console)].slice(0, 8), pageErrors: rec.pageErrors.slice(0, 5),
      audio, layout: layout(bs, VW), isNew: !seen.has(key) };
    rec.failed = []; rec.external = []; rec.console = []; rec.pageErrors = [];
    if (s.isNew) { seen.add(key); states.push(s); await page.screenshot({ path: path.join(outDir, `s${String(idx).padStart(3, '0')}.png`) }); }
    return { s, bs, key };
  }
  // 点每一个声音类按钮：核对有播放记录且成功、音频请求不是非 200；点了换页的不判（记 navigated）
  async function soundCheck(trail, bs, baseTexts) {
    const out = [];
    const labels = [...new Set(bs.map(b => b.label))].filter(l => l && SOUND.test(l) && l.length <= 14 && !/考场|听选|小游戏|单元总览/.test(l) && !SKIP.test(l)).slice(0, 12);
    for (const label of labels) {
      let b = (await buttons()).find(x => x.label === label);
      if (!b) { if (!(await replay(trail))) { out.push({ label, result: 'unreachable' }); continue; } b = (await buttons()).find(x => x.label === label); if (!b) { out.push({ label, result: 'unreachable' }); continue; } }
      await page.evaluate(() => window.__audio.splice(0));
      const failedBefore = rec.failed.length;
      // 按钮在屏外（长页面的朗读喇叭常在折叠线下）：滚进视口再点，否则点到的是别处
      for (let i = 0; i < 10 && (b.y + b.h / 2 > VH - 60 || b.y + b.h / 2 < 60); i++) {
        await page.mouse.move(VW / 2, VH / 2);
        await page.mouse.wheel(0, b.y > VH / 2 ? 300 : -300);
        await page.waitForTimeout(350);
        b = (await buttons()).find(x => x.label === label) || b;
      }
      await page.mouse.click(b.x + b.w / 2, b.y + b.h / 2);
      await page.waitForTimeout(2000);
      const audio = await page.evaluate(() => window.__audio.splice(0));
      const newFailed = rec.failed.slice(failedBefore).filter(f => /\.(mp3|wav|ogg|m4a|aac)|audio|voice/i.test(f));
      const now = (await texts()).join('|');
      let result;
      // 先看有没有声音：朗读时页面文字常会变（高亮、提示），但只要播放记录成功就算有声
      if (newFailed.length || audio.some(a => a.ok === false)) result = 'fail';
      else if (audio.some(a => a.ok === true)) result = 'ok';
      else if (now !== baseTexts) result = 'navigated';
      else result = 'silent';
      if (now !== baseTexts) await replay(trail);
      out.push({ label, result, audio: audio.map(a => `${a.ok ? '✓' : '✗'} ${String(a.src).split('/').pop()}${a.err ? ' ' + a.err : ''}`), failedRequests: newFailed });
    }
    return out;
  }
  async function dfs(trail, depth) {
    if (states.length >= BUDGET) return;
    const { s, bs } = await snapshot(trail, '');
    if (s.isNew) { s.sound = await soundCheck(trail, bs, (await texts()).join('|')); }
    if (!s.isNew || depth >= MAXDEPTH) return;
    let todo = [...new Set(bs.map(b => b.label))].filter(l => l && !SKIP.test(l)).slice(0, 30);
    const PRI = /跳过|继续学习|开始|进入|第 ?1 课|第一/;
    todo.sort((a, b) => (PRI.test(b) ? 1 : 0) - (PRI.test(a) ? 1 : 0));
    if (depth === 0 && ONLY) todo = todo.filter(l => ONLY === 'home' ? !SUBJ.test(l) : l.startsWith(ONLY));
    for (const label of todo) {
      if (states.length >= BUDGET) return;
      const cur = await buttons();
      let b = cur.find(x => x.label === label);
      if (!b) { if (!(await replay(trail))) continue; b = (await buttons()).find(x => x.label === label); if (!b) continue; }
      const before = (await texts()).join('|');
      clicked.add(label);
      await clickAt(b);
      const after = (await texts()).join('|');
      if (after === before) continue;                       // 点了没有变化（提示条、开关等）
      await dfs([...trail, { label }], depth + 1);
      // 回到上一层：优先点返回类按钮，失败则重载重放
      const back = (await buttons()).find(x => BACK.test(x.label));
      let ok = false;
      if (back) { await clickAt(back); ok = (await texts()).join('|') === before; }
      if (!ok) await replay(trail);
    }
  }
  await load();
  function writeReport(final) {
    const allLabels = [...new Set(states.flatMap(s => s.buttons))].filter(Boolean);
    const notClicked = allLabels.filter(l => !clicked.has(l));
    // 无效判定：页面没打开 / 一个按钮都没点到，不能当「没问题」
    const invalid = [];
    if (!states.length || !states[0].buttons.length) invalid.push('首页没有任何可点按钮（页面没打开或没渲染）');
    if (clicked.size === 0) invalid.push('一个按钮都没点到');
    if (ONLY && ONLY !== 'home' && states.length < 3) invalid.push(`只扫到 ${states.length} 个页面，没进到「${ONLY}」里面`);
    if (final && invalid.length) console.error('扫描无效：' + invalid.join('；'));
    const bad = states.filter(s => s.failed.length || s.external.length || s.pageErrors.length || s.layout.length || s.audio.some(a => a.ok === false));
    fs.writeFileSync(path.join(outDir, 'report.json'), JSON.stringify({ viewport: `${VW}x${VH}`, pages: states.length, invalid, clicked: clicked.size, mockApiCalls: [...new Set(mockLog)], states }, null, 1));
    let md = `# 全站扫描 ${VW}×${VH}\n\n页面（去重后）${states.length} 个，有问题 ${bad.length} 个。截图在同目录 sNNN.png。\n\n`;
    if (invalid.length) md += `**⚠ 本块扫描无效（不能算通过）：${invalid.join('；')}**\n\n`;
    md += `## 自动发现的问题\n\n`;
    for (const s of bad) {
      md += `### s${String(s.id).padStart(3, '0')} ${s.trail.join(' › ') || '首页'}\n`;
      for (const f of s.failed) md += `- 资源非 200：${f}\n`;
      for (const f of s.external) md += `- 外部请求：${f}\n`;
      for (const f of s.pageErrors) md += `- 页面异常：${f}\n`;
      for (const f of s.layout) md += `- 版面：${f}\n`;
      for (const a of s.audio.filter(a => a.ok === false)) md += `- 声音播放失败：${a.src} ${a.err || ''}\n`;
      md += '\n';
    }
    md += `## 声音（有播放记录的页面）\n\n`;
    for (const s of states.filter(s => s.audio.length)) md += `- s${String(s.id).padStart(3, '0')} ${s.trail.join(' › ')}：${s.audio.map(a => `${a.ok ? '✓' : '✗'} ${String(a.src).split('/').pop()}`).join('，')}\n`;
    md += `\n## 声音按钮点测（朗读/慢读/听一听/听单词等）\n\n`;
    const snd = states.flatMap(s => (s.sound || []).map(x => ({ page: `s${String(s.id).padStart(3, '0')} ${s.trail.join(' › ') || '首页'}`, ...x })));
    const cnt = r => snd.filter(x => x.result === r).length;
    md += `共点 ${snd.length} 个：有声 ${cnt('ok')}，没响（silent）${cnt('silent')}，播放失败 ${cnt('fail')}，点了换页未判 ${cnt('navigated')}，没点到 ${cnt('unreachable')}。\n\n`;
    for (const x of snd.filter(x => x.result === 'silent' || x.result === 'fail' || x.result === 'unreachable')) md += `- ✗ [${x.result}] ${x.page} › 「${x.label}」${(x.audio || []).join('，')}${(x.failedRequests || []).length ? ' 请求失败：' + x.failedRequests.join('，') : ''}\n`;
    md += `\n## 需要人看的\n\n- 逐页看截图：版面是否整齐、提示是否自相矛盾、文字是否被裁切（脚本只能查横向溢出与点按目标大小）。\n- 游戏玩一整局、单元测试答完评分：见 docs/planning/final-recheck/checklist.md 中标「手动/通关脚本」的项。\n- 按钮标签出现 ${allLabels.length} 个，已点 ${clicked.size} 个；没点到的（深度/预算外或在跳过名单）：${notClicked.length} 个，需要补点或人工：\n${notClicked.map(l => '  - ' + l).join('\n')}\n`;
    fs.writeFileSync(path.join(outDir, 'report.md'), md);
    if (final && invalid.length) process.exitCode = 2;
    console.log(`页面 ${states.length}，有问题 ${bad.length}，报告 ${path.join(outDir, 'report.md')}`);
  }
  const _tm = setInterval(() => { try { writeReport(false); } catch (e) {} }, 30000);
  await dfs([], 0);
  clearInterval(_tm);
  await browser.close(); srv.close();
  writeReport(true);
})();
