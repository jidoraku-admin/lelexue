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
  化学: { lesson: /^学 · /, unit: null },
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
    let stuck = 0;
    for (let i = 0; i < 30; i++) {
      rec.screens++;
      const ns = await s.nodes();
      for (const n of ns) if (n.click && (n.x < -1 || n.x + n.w > +W + 1)) rec.bad.push('横向出屏:' + n.t.slice(0, 12));
      const f0 = s.log.http404.length;
      const labs = [...new Set(ns.filter(n => n.click && SOUND.test(n.t)).map(n => n.t.split('\n')[0]))];
      for (const lab of labs) {
        await s.media();
        const ok = await s.click(lab); await w(600); const m = await s.media();
        rec.sound.push({ lab, screen: i, counter: await counter(), clicked: ok, plays: m.length, good: m.filter(x => x.ok).length, rej: m.filter(x => x.rej || x.err).length });
      }
      if (s.log.http404.length > f0) rec.bad.push('404:' + s.log.http404.slice(f0).join(','));
      const before = await counter();
      const nx = await exactNode(/^下一屏/) || await exactNode(/^下一步/); if (!nx) break;
      await s.page.mouse.click(nx[0], nx[1]); await w(900);
      if ((await counter()) === before && before) {
        // 本屏要先作答才能往下：依次点本屏的选项，直到能前进
        const opts = ns.filter(n => n.click && n.t && !n.t.includes('\n') && !NAV.test(n.t) && !SOUND.test(n.t) && n.y > 150 && n.y < +H - 90).slice(0, 4);
        let moved = false;
        for (const o of opts) {
          await s.click(o.t); await w(500);
          const nx2 = await exactNode(/^下一屏/); if (nx2) { await s.page.mouse.click(nx2[0], nx2[1]); await w(900); }
          if ((await counter()) !== before) { moved = true; break; }
        }
        if (!moved) { rec.note.push('第 ' + (i + 1) + ' 屏需要作答才能往下，脚本没能答过：' + before); if (++stuck >= 1) break; }
      }
    }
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
  } else plan = (await labels(cfg.lesson)).map(l => ({ lesson: l }));
  report.planned = plan.length; save();
  for (const p of plan) {
    const rec = { unit: p.unit || '', lesson: p.lesson.slice(0, 40), screens: 0, sound: [], bad: [], note: [] };
    try {
      await open();
      if (p.unit) { await s.click(p.unit); await w(900); }
      if (!await s.click(p.lesson)) { rec.note.push('找不到课行'); report.lessons.push(rec); save(); continue; }
      await w(1500);
      if (cfg.learn) { const q = await exactNode(cfg.learn); if (q) { await s.page.mouse.click(q[0], q[1]); await w(1800); } else rec.note.push('找不到学入口'); }
      await screens(rec);
      await s.shot(`${subj}_${report.lessons.length}_last`);
    } catch (e) { rec.note.push('异常:' + String(e).slice(0, 60)); }
    report.lessons.push(rec); save();
  }
  await s.b.close();
})();
