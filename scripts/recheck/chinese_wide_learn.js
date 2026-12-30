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
      await s.page.mouse.move(+W / 2, +H / 2); await s.page.mouse.wheel(0, -3000); await w(600); await s.page.mouse.wheel(0, 600); await w(700);
      let q = await exact('第一步 学') || await exact('学（已学');
      if (!q) { rec.note.push('找不到学入口'); out.push(rec); continue; }
      await s.page.mouse.click(q[0], q[1]); await w(2500);
      const done = new Set(); let still = 0;
      for (let i = 0; i < 70 && still < 4; i++) {
        const items = await s.page.evaluate(([W, H]) => [...document.querySelectorAll('flt-semantics')].map(e => { const r = e.getBoundingClientRect(); return { id: e.id, t: (e.getAttribute('aria-label') || e.innerText || '').trim().split('\n')[0], x: r.x + r.width / 2, y: r.y + r.height / 2, w: r.width, h: r.height, ok: r.y > 110 && r.y + r.height < H - 40 && r.width > 0 }; }).filter(n => n.ok && /^(朗读|听读音|听一听|听单词|慢读|播放)/.test(n.t)), [+W, +H]);
        for (const n of items) {
          if (done.has(n.id)) continue; done.add(n.id);
          await s.media(); const f0 = s.log.http404.length;
          await s.page.mouse.click(n.x, n.y); await w(900); const m = await s.media();
          rec.sound.push({ lab: n.t, screen: i, plays: m.length, good: m.filter(x => x.ok || (x.src || '').startsWith('data:')).length, rej: m.filter(x => x.rej || x.err).length });
          if (s.log.http404.length > f0) rec.bad.push('404:' + s.log.http404.slice(f0).join(','));
        }
        const before = await s.page.evaluate(() => document.scrollingElement ? 0 : 0);
        const prevCount = done.size;
        await s.page.mouse.move(+W / 2, +H / 2); await s.page.mouse.wheel(0, 380); await w(450);
        // 滚到底判断：连续几次滚动后没有新的声音按钮出现
        const bottom = await s.page.evaluate(() => [...document.querySelectorAll('flt-semantics')].some(e => /^(完成|回到课列表|下一课)/.test((e.getAttribute('aria-label') || '').trim())));
        still = done.size === prevCount ? still + 1 : 0;
      }
      rec.screens = 1;
      await s.shot('L' + L + '_wide_last');
    } catch (e) { rec.note.push('异常:' + String(e).slice(0, 60)); }
    out.push(rec); fs.writeFileSync(`${OUT}/${tag}_flow.json`, JSON.stringify(out, null, 1));
  }
  await s.b.close();
})();
