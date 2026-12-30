// 数学/物理/化学逐课进「学」页、逐屏点每个声音按钮（朗读、听读音、听…）并记录是否出声、有无 404。
// 用法：node learn_audio.js <科目 数学|物理|化学> <宽> <高> <标签>   环境变量同 chinese_lib.js（BASE_URL、CANVASKIT_DIR、RECHECK_OUT）
// 构建须带 --dart-define=HUB_DEV_USER_ID=test-u1 --dart-define=LELEXUE_UNLOCK_ALL=true。
// 出声判定：HTMLMediaElement.play 成功进入 playing，或 speechSynthesis.speak 被调用（headless 无声卡，只能证明发了声指令）。
const { start, BASE } = require('./chinese_lib');
const fs = require('fs');
const OUT = process.env.RECHECK_OUT || '/tmp/recheck-out';
const SOUND = /^(朗读|听读音|听一听|听单词|慢读|播放)/;
const CFG = {
  物理: { lesson: /^第 \d+ 节 .*学 练 闯/, unit: null },
  化学: { lesson: /^学 · /, unit: null, ordinal: true },
  数学: { lesson: /^第 \d+ 课 .*学 练 闯/, unit: /^第[一二三四五六七八九十]+单元 [^\n]*$/, learn: /^学 / },
};
(async () => {
  const [, , subj, W, H, tag] = process.argv; const cfg = CFG[subj];
  const s = await start(+W, +H, tag); const w = ms => s.page.waitForTimeout(ms);
  const report = { subject: subj, viewport: `${W}x${H}`, lessons: [] };
  const save = () => fs.writeFileSync(`${OUT}/${tag}_${subj}_learn.json`, JSON.stringify(report, null, 1));
  const labels = async re => { const c = await require('./chinese_lib').collect(s, 14); return [...new Set(c.map(n => n.t).filter(t => re.test(t)))]; };
  const open = async () => { await s.page.goto(BASE + '/'); await w(6500); await s.page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click()); await w(1000); await s.click(subj); await s.click('知道了'); await w(700); };
  const exactNode = async re => s.page.evaluate(src => { const r = new RegExp(src); const e = [...document.querySelectorAll('flt-semantics')].find(e => { const t = (e.getAttribute('aria-label') || e.innerText || '').trim(); return r.test(t) && !t.includes('\n') && e.getBoundingClientRect().width > 0; }); if (!e) return null; const b = e.getBoundingClientRect(); return [b.x + b.width / 2, b.y + b.height / 2]; }, re.source);
  const counter = async () => s.page.evaluate(() => { const t = [...document.querySelectorAll('flt-semantics')].map(e => (e.getAttribute('aria-label') || e.innerText || '').trim()).find(t => /第 \d+ \/ \d+ 屏/.test(t)); const m = t && t.match(/第 \d+ \/ \d+ 屏/); return m ? m[0] : ''; });
  const NAV = /^(退出|返回|报告问题|重试|上一屏|下一屏|上一步|下一步|跳过|关闭|第 \d+ 步|学$|练$|闯$|知识卡册|看故事)/;
  const screens = async rec => {
    const soundDone = new Set(); const tried = {};
    for (let i = 0; i < 30; i++) {
      rec.screens++;
      const ns = await s.nodes();
      for (const n of ns) if (n.click && (n.x < -1 || n.x + n.w > +W + 1)) rec.bad.push('横向出屏:' + n.t.slice(0, 12));
      const f0 = s.log.http404.length;
      const cnt0 = (await counter()) + '|' + ns.filter(n => n.t && !NAV.test(n.t) && !SOUND.test(n.t)).map(n => n.t.slice(0, 14)).join(',').slice(0, 120);
      const labs = soundDone.has(cnt0) ? [] : [...new Set(ns.filter(n => n.click && SOUND.test(n.t)).map(n => n.t.split('\n')[0]))];
      if (labs.length) soundDone.add(cnt0);
      for (const lab of labs) {
        await s.media();
        const ok = await s.click(lab); await w(600); const m = await s.media();
        rec.sound.push({ lab, screen: i, counter: await counter(), clicked: ok, plays: m.length, good: m.filter(x => x.ok).length, rej: m.filter(x => x.rej || x.err).length });
      }
      if (s.log.http404.length > f0) rec.bad.push('404:' + s.log.http404.slice(f0).join(','));
      if (labs.length) await w(4600); // headless 没有语音，朗读器 4 秒后才放行「下一屏」
      const before = await counter();
      if (process.env.DBG && i >= 1 && i <= 3) await s.shot('dbg_' + i);
      if (process.env.DBG) console.log('screen', i, before, labs.join('/'));
      let nx = await exactNode(/^下一屏/) || await exactNode(/^下一步/) || await exactNode(/^收入知识卡册|^完成|^去练习|^学完了/);
      if (!nx && !before) { rec.note.push('最后一屏没有下一屏/完成按钮，视为学完'); break; }
      if (!nx) {
        // 互动屏：本屏要先选对才有「下一屏」。轮流试选项（选错会退回上一屏重看，下一圈再试下一个选项）
        const opts = ns.filter(n => n.click && n.t && !n.t.includes('\n') && !NAV.test(n.t) && !SOUND.test(n.t) && !/回看/.test(n.t) && n.y > 150 && n.y < +H - 60).slice(0, 5);
        const k = before; tried[k] = (tried[k] || 0);
        if (tried[k] >= opts.length * 2 || !opts.length) { rec.note.push('第 ' + (i + 1) + ' 屏互动题试遍选项仍过不去（' + before + '）'); break; }
        const o = opts[tried[k]++ % opts.length];
        const oq = await s.page.evaluate(t => { const e = [...document.querySelectorAll('flt-semantics')].find(e => (e.getAttribute('aria-label') || e.innerText || '').trim() === t && e.getBoundingClientRect().width > 0); if (!e) return null; const r = e.getBoundingClientRect(); return [r.x + r.width / 2, r.y + r.height / 2]; }, o.t);
        if (oq) await s.page.mouse.click(oq[0], oq[1]); else await s.click(o.t);
        await w(1200);
        // 选错会出现「回看对应的一屏」：点它退回去重看，下一圈再试别的选项
        const rv = await s.page.evaluate(() => { const e = [...document.querySelectorAll('flt-semantics')].find(e => /^回看对应的一屏/.test((e.getAttribute('aria-label') || e.innerText || '').trim()) && e.getBoundingClientRect().width > 0); if (!e) return null; const r = e.getBoundingClientRect(); return [r.x + r.width / 2, r.y + r.height / 2]; });
        if (rv && !(await exactNode(/^下一屏/))) { await s.page.mouse.click(rv[0], rv[1]); await w(1200); }
        continue;
      }
      if (false) {
        if (!nx) { rec.note.push('第 ' + (i + 1) + ' 屏没有下一屏按钮且选项都点过仍不出现（' + before + '），没走完'); break; }
      }
      const last = /^(收入知识卡册|完成|去练习|学完了)/.test(await s.page.evaluate(([x, y]) => { const e = document.elementFromPoint(x, y); return e ? (e.getAttribute('aria-label') || e.innerText || '') : ''; }, nx));
      const c0 = await counter();
      await s.page.mouse.click(nx[0], nx[1]); await w(1300);
      if ((await counter()) === c0 && !last) { await s.page.mouse.click(nx[0], nx[1] + 1); await w(1300); }
      if (process.env.DBG) console.log('  click next', nx, c0, '->', await counter());
      if (last) break;
    }
  };
  // 滚动列表，按创建顺序收集「学 · 先看本课」（文字严格等于、不含换行）节点；want 为需要的个数，找到第 want 个就停并返回其中心坐标
  const collectOrdinal = async want => {
    const ids = []; let pos = null;
    for (let i = 0; i < 80; i++) {
      const r = await s.page.evaluate(() => [...document.querySelectorAll('flt-semantics')].filter(e => (e.getAttribute('aria-label') || e.innerText || '').trim() === '学 · 先看本课').map(e => { const b = e.getBoundingClientRect(); return [e.id, b.x + b.width / 2, b.y + b.height / 2]; }));
      for (const [id, x, y] of r) if (!ids.includes(id)) { ids.push(id); if (ids.length === want + 1 && y > 110 && y < +H - 60) pos = [x, y]; }
      if (pos) return pos;
      await s.page.mouse.move(+W / 2, +H / 2); await s.page.mouse.wheel(0, 450); await w(350);
    }
    return want >= 1e9 ? ids : null;
  };
  await open();
  let plan = [];
  if (cfg.unit) {
    const units = await labels(cfg.unit);
    for (let u = 0; u < units.length; u++) {
      await open(); await s.click(units[u]); await w(900);
      const ls = await labels(cfg.lesson);
      for (const l of ls) plan.push({ unit: units[u], lesson: l });
    }
  } else if (cfg.ordinal) {
    // 化学：每课一张卡、学入口文字都叫「学 · 先看本课」，按出现顺序编号（滚动方式固定，节点编号顺序稳定）
    const ids = await collectOrdinal(1e9);
    plan = ids.map((_, i) => ({ lesson: '学 · 先看本课 #' + (i + 1), ord: i }));
  } else plan = (await labels(cfg.lesson)).map(l => ({ lesson: l }));
  report.planned = plan.length; save();
  if (process.env.LESSON_ONLY) plan = plan.filter((_, i) => String(process.env.LESSON_ONLY).split(',').includes(String(i)));
  for (const p of plan) {
    const rec = { unit: p.unit || '', lesson: p.lesson.slice(0, 40), screens: 0, sound: [], bad: [], note: [] };
    try {
      await open();
      if (p.unit) { await s.click(p.unit); await w(900); }
      if (p.ord !== undefined) {
        const q = await collectOrdinal(p.ord);
        if (!q) { rec.note.push('找不到第 ' + (p.ord + 1) + ' 个学入口'); report.lessons.push(rec); save(); continue; }
        await s.page.mouse.click(q[0], q[1]);
      } else if (!await s.click(p.lesson)) { rec.note.push('找不到课行'); report.lessons.push(rec); save(); continue; }
      await w(1500);
      if (cfg.learn) { const q = await exactNode(cfg.learn); if (q) { await s.page.mouse.click(q[0], q[1]); await w(1800); } else rec.note.push('找不到学入口'); }
      await screens(rec);
      await s.shot(`${subj}_${report.lessons.length}_last`);
    } catch (e) { rec.note.push('异常:' + String(e).slice(0, 60)); }
    report.lessons.push(rec); save();
  }
  await s.b.close();
})();
