// 语文宽屏「学」页是整页（不是逐屏）：滚到底，沿途把每个声音按钮（朗读、听读音…）各点一次，记录是否出声、404。
// 用法：node chinese_wide_learn.js <宽> <高> <单元中文数字> <起课-止课> <标签>   环境变量同 chinese_lib.js
const { start, BASE } = require('./chinese_lib');
const fs = require('fs');
const OUT = process.env.RECHECK_OUT || '/tmp/recheck-out';
const SOUND = /^(朗读|听读音|听一听|听单词|慢读|播放|听)/;
(async () => {
  const [, , W, H, unit, lessons, tag] = process.argv; const [l0, l1] = lessons.split('-').map(Number);
  const s = await start(+W, +H, tag); const w = ms => s.page.waitForTimeout(ms);
  const out = [];
  for (let L = l0; L <= l1; L++) {
    const rec = { lesson: L, screens: 1, sound: [], bad: [], note: [] };
    try {
      await s.page.goto(BASE + '/'); await w(6500);
      await s.page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click()); await w(1000);
      await s.click('语文'); await s.click('知道了'); await w(600);
      await s.click('第' + unit + '单元 第' + unit + '单元'); await w(700);
      if (!await s.click('第 ' + L + ' 课')) { rec.note.push('找不到课行'); out.push(rec); continue; } await w(800);
      const exact = async lab => s.page.evaluate(lab => { const e = [...document.querySelectorAll('flt-semantics')].find(e => { const t = (e.getAttribute('aria-label') || e.innerText || '').trim(); return t.startsWith(lab) && !t.includes('\n') && e.getBoundingClientRect().width > 0; }); if (!e) return null; const r = e.getBoundingClientRect(); return [r.x + r.width / 2, r.y + r.height / 2]; }, lab);
      await s.page.mouse.move(+W / 2, +H / 2); await s.page.mouse.wheel(0, -3000); await w(900); // 宽屏入口在顶部（y≈222）；下滚会被固定页眉盖住，点到「学」页签而不是入口
      let q = await exact('第一步 学') || await exact('学（已学');
      if (!q) { rec.note.push('找不到学入口'); out.push(rec); continue; }
      await s.page.mouse.click(q[0], q[1]); await w(2500);
      // 宽屏学页也是逐屏（第 N / M 题 + 上一屏/下一屏），每屏内容在内部滚动区：先滚到底让喇叭露出，再点每个声音按钮，最后点「下一屏」。
      const cnt = async () => s.page.evaluate(() => { const e = [...document.querySelectorAll('flt-semantics')].map(e => (e.getAttribute('aria-label') || e.innerText || '').trim()).find(t => /^第 \d+ \/ \d+ 题/.test(t)); return e ? e.split('\n')[0] : ''; });
      const find = async re => s.page.evaluate(([src, W, H]) => { const re = new RegExp(src); return [...document.querySelectorAll('flt-semantics')].map(e => { const r = e.getBoundingClientRect(); return { id: e.id, t: (e.getAttribute('aria-label') || e.innerText || '').trim().split('\n')[0], x: r.x + r.width / 2, y: r.y + r.height / 2, w: r.width, h: r.height }; }).filter(n => re.test(n.t) && n.w > 0 && n.y > 100 && n.y < H); }, [re.source, +W, +H]);
      let last = '';
      for (let i = 0; i < 30; i++) {
        const c = await cnt(); rec.screens = i + 1;
        const done = new Set();
        for (let k = 0; k < 8; k++) {
          for (const n of await find(/^(朗读|听读音|听一听|听单词|慢读)/)) {
            const key = n.t + n.id; if (done.has(key)) continue; done.add(key);
            await s.media(); const f0 = s.log.http404.length;
            await s.page.mouse.click(n.x, n.y); await w(1200); const m = await s.media();
            rec.sound.push({ kind: m.length === 0 ? '无调用' : m.some(x => !(x.src || '').startsWith('tts:')) ? '配音文件' : '浏览器朗读', srcs: m.map(x => (x.src || '').slice(-50)), lab: n.t, screen: i, counter: c, plays: m.length, good: m.filter(x => x.ok || (x.src || '').startsWith('data:')).length, rej: m.filter(x => x.rej || x.err).length });
            if (s.log.http404.length > f0) rec.bad.push('404:' + s.log.http404.slice(f0).join(','));
          }
          await s.page.mouse.move(+W / 2, +H / 2 - 100); await s.page.mouse.wheel(0, 300); await w(350);
        }
        const nx = (await find(/^(下一屏|完成|收入|去练习)/)).pop();
        if (!nx || nx.t !== '下一屏') { if (nx) rec.note.push('末屏按钮:' + nx.t); break; }
        await s.page.mouse.click(nx.x, nx.y); await w(1200);
        if ((await cnt()) === c) { rec.note.push('下一屏点不动@' + c); break; }
      }

      await s.shot('L' + L + '_wide_last');
    } catch (e) { rec.note.push('异常:' + String(e).slice(0, 60)); }
    out.push(rec); fs.writeFileSync(`${OUT}/${tag}_flow.json`, JSON.stringify(out, null, 1));
  }
  await s.b.close();
})();
