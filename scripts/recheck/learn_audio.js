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
  const counter = async () => s.page.evaluate(() => { const t = [...document.querySelectorAll('flt-semantics')].map(e => (e.getAttribute('aria-label') || e.innerText || '').trim()).find(t => /第 \d+ \/ \d+ [屏题]/.test(t)); const m = t && t.match(/第 \d+ \/ \d+ [屏题]/); return m ? m[0] : ''; });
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
      if (labs.length && process.env.SETTLE_MS) await w(+process.env.SETTLE_MS);
      for (const lab of labs) {
        await s.media();
        const ok = await s.click(lab); await w(600); const m = await s.media();
        let retry = null;
        if (m.length === 0) { // 无调用：等动画停、按精确坐标再点一次，区分「点偏了」与「点中了但没调用朗读」
          await w(2500); const nn = (await s.nodes()).filter(n => n.click && n.t.split('\n')[0] === lab);
          retry = { n: nn.length, rect: nn[0] ? [Math.round(nn[0].x), Math.round(nn[0].y), Math.round(nn[0].w), Math.round(nn[0].h)] : null };
          if (nn[0]) {
            let cur = nn[0], k = 0; // 喇叭在可见区下面：在内容区里往下滚，直到进入可见区再点
            while (cur && cur.y > +H - 90 && k++ < 8) { await s.page.mouse.move(+W / 2, +H / 2); await s.page.mouse.wheel(0, 300); await w(500); cur = (await s.nodes()).filter(n => n.click && n.t.split('\n')[0] === lab)[0]; }
            await s.shot('nocall_' + tag + '_' + i); retry.console = s.log.console.slice(-3); retry.scrolled = k; if (cur) { retry.rect2 = [Math.round(cur.x), Math.round(cur.y)]; await s.media(); await s.page.mouse.click(cur.x, cur.y); await w(1500); retry.plays = (await s.media()).length;
              if (!retry.plays) { // 互动题屏手机上喇叭常在可见区上方（内容被滚下去了）：先往回滚到顶再点
                await s.page.mouse.move(+W / 2, +H / 2); await s.page.mouse.wheel(0, -1500); await w(600);
                const up = (await s.nodes()).filter(n => n.click && n.t.split('\n')[0] === lab)[0];
                if (up) { retry.rectTop = [Math.round(up.x), Math.round(up.y)]; await s.media(); await s.page.mouse.click(up.x, up.y); await w(1500); const mu = await s.media(); if (mu.length) { retry.plays = mu.length; retry.viaTop = 1; } }
              }
              if (!retry.plays) { // 语义节点坐标与画面上的喇叭错位（该屏有动画/滑块时出现）：在节点同一竖线附近按画面从上往下扫一遍
                for (let y = 90; y < +H - 120 && !retry.plays; y += 30) { await s.media(); for (const dx of [23, 0, 46]) { if (retry.plays) break; await s.page.mouse.click(Math.min(+W - 10, cur.x + dx), y); await w(450); const m2 = await s.media(); if (m2.length) { retry.plays = m2.length; retry.visY = y; retry.visDx = dx; retry.kindVis = m2.some(x => !(x.src || '').startsWith('tts:')) ? '配音文件' : '浏览器朗读'; } } }
              }
            }
          }
        }
        rec.sound.push({ retry, lab, screen: i, counter: await counter(), clicked: ok, plays: m.length, good: m.filter(x => x.ok).length, rej: m.filter(x => x.rej || x.err).length, kind: m.length === 0 ? '无调用' : m.some(x => !(x.src || '').startsWith('tts:')) ? '配音文件' : '浏览器朗读', srcs: m.map(x => (x.src || '').slice(-60)) });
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
        await s.page.mouse.move(+W / 2, +H / 2); await s.page.mouse.wheel(0, 200); await w(400); const nsg = await s.nodes(); // 选项可能在可见区下面：先往下滚一点再取
        const opts = nsg.filter(n => n.click && n.t && !n.t.includes('\n') && !NAV.test(n.t) && !SOUND.test(n.t) && !/回看/.test(n.t) && n.y > 150 && n.y < +H - 60).slice(0, 5);
        const k = before; tried[k] = (tried[k] || 0);
        if (tried[k] >= opts.length * 2 || !opts.length) { rec.note.push('第 ' + (i + 1) + ' 屏互动题试遍选项仍过不去（' + before + '）'); break; }
        const o = process.env.GATE_REV ? opts[opts.length - 1 - (tried[k]++ % opts.length)] : opts[tried[k]++ % opts.length]; if (process.env.DBG) console.log("  gate", k, opts.map(x => x.t + "@" + Math.round(x.y)).join(" / "), "->", o.t);
        const oq = await s.page.evaluate(t => { const e = [...document.querySelectorAll('flt-semantics')].find(e => (e.getAttribute('aria-label') || e.innerText || '').trim() === t && e.getBoundingClientRect().width > 0); if (!e) return null; const r = e.getBoundingClientRect(); return [r.x + r.width / 2, r.y + r.height / 2]; }, o.t);
        if (oq) await s.page.mouse.click(oq[0], oq[1] - (tried[k] > opts.length ? 68 : 0)); else await s.click(o.t); // 第二圈起按画面偏移 -68px 再点（语义坐标与画面错位时）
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
      if ((await counter()) === c0 && !last && c0) {
        // 下一屏点了没动（灰着的互动屏）：当作要先作答，轮流试本屏选项
        await s.page.mouse.move(+W / 2, +H / 2); await s.page.mouse.wheel(0, 200); await w(400); const ns2 = await s.nodes();
        const opts2 = ns2.filter(n => n.click && n.t && !n.t.includes('\n') && !NAV.test(n.t) && !SOUND.test(n.t) && !/回看/.test(n.t) && n.y > 150 && n.y < +H - 60).slice(0, 5);
        const k2 = c0; tried[k2] = (tried[k2] || 0);
        if (!opts2.length || tried[k2] >= opts2.length * 2) { rec.note.push('第 ' + (i + 1) + ' 屏下一屏点不动且选项试遍仍过不去（' + c0 + '）'); break; }
        const o2 = opts2[tried[k2]++ % opts2.length];
        const oq2 = await s.page.evaluate(t => { const e = [...document.querySelectorAll('flt-semantics')].find(e => (e.getAttribute('aria-label') || e.innerText || '').trim() === t && e.getBoundingClientRect().width > 0); if (!e) return null; const r = e.getBoundingClientRect(); return [r.x + r.width / 2, r.y + r.height / 2]; }, o2.t);
        if (oq2) { await s.page.mouse.click(oq2[0], oq2[1] - (tried[k2] > opts2.length ? 68 : 0)); await w(1200); }
        continue;
      }
      if (process.env.DBG) console.log('  click next', nx, c0, '->', await counter());
      if (last) break;
    }
  };
  // 化学：每课一张卡、学入口文字都叫「学 · 先看本课」。按「滚动步数×450＋节点 y」的绝对位置编号（同样的滚动方式，位置可复现）。
  // 入口节点可能与卡内其它行合并成一个多行节点（第一行是学入口）：这种取节点顶部 +14px。
  const STEP = 450;
  const learnNodes = async () => s.page.evaluate(() => [...document.querySelectorAll('flt-semantics')].map(e => { const t = (e.getAttribute('aria-label') || e.innerText || '').trim(); const b = e.getBoundingClientRect(); return { t, x: b.x + b.width / 2, y: b.y, h: b.height, w: b.width }; }).filter(n => n.w > 0 && /^学 · /.test(n.t)).map(n => ({ x: n.x, y: n.t.includes('\n') ? n.y + 14 : n.y + n.h / 2 })));
  const collectOffsets = async () => {
    const offs = [];
    for (let i = 0; i < 90; i++) {
      for (const n of await learnNodes()) { const o = i * STEP + n.y; if (!offs.some(v => Math.abs(v - o) < 60)) offs.push(o); }
      await s.page.mouse.move(+W / 2, +H / 2); await s.page.mouse.wheel(0, STEP); await w(350);
    }
    return offs.sort((p, q) => p - q);
  };
  const openOffset = async off => {
    const n = Math.max(0, Math.floor((off - 300) / STEP));
    for (let i = 0; i < n; i++) { await s.page.mouse.move(+W / 2, +H / 2); await s.page.mouse.wheel(0, STEP); await w(350); }
    await w(500);
    const want = off - n * STEP;
    const c = (await learnNodes()).filter(x => x.y > 110 && x.y < +H - 50).sort((p, q) => Math.abs(p.y - want) - Math.abs(q.y - want))[0];
    if (!c || Math.abs(c.y - want) > 120) return false;
    await s.page.mouse.click(c.x, c.y); return true;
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
    const offs = await collectOffsets();
    plan = offs.map((o, i) => ({ lesson: '学入口 #' + (i + 1), ord: o }));
  } else plan = (await labels(cfg.lesson)).map(l => ({ lesson: l }));
  if (cfg.ordinal) {
    // 化学：不重新加载，顺着列表往下走。点一课的学入口→逐屏点朗读→「退出」回列表（滚动位置保留）→取下一个比上次点击位置更靠下的学入口
    // 学入口文字都一样：用入口下面紧跟的前几行（如「认识 1★ · 氧气」「应用 2★ · 氧气」）当课的名字，靠名字去重，不靠位置。
    const doneKeys = new Set(); let idle = 0, n = 0;
    const toTop = async () => { const a = (await visible())[0]; await s.page.mouse.move(a ? a.x : +W / 2, +H / 2); for (let k = 0; k < 40; k++) { await s.page.mouse.wheel(0, -1500); await w(120); } await w(600); };
    const visible = async () => s.page.evaluate(([H]) => { const all = [...document.querySelectorAll('flt-semantics')].map(e => { const t = (e.getAttribute('aria-label') || e.innerText || '').trim(); const b = e.getBoundingClientRect(); return { t: t.split('\n')[0], full: t, x: b.x + b.width / 2, y: b.y, h: b.height, w: b.width }; }).filter(n => n.w > 0 && n.h > 0 && n.h < 200).sort((p, q) => p.y - q.y); const out = []; all.forEach((n, i) => { if (/^学 · /.test(n.t)) { const nxt = all.slice(i + 1, i + 4).map(x => x.t).join(' | '); out.push({ x: n.x, y: n.full.includes('\n') ? n.y + 14 : n.y + n.h / 2, key: nxt, vis: n.y > 110 && n.y < H - 50 }); } }); return out; }, [+H]);
    await toTop(); // 进化学首页时列表停在当前课（常在末尾），先回到最上面再往下走
    while (n < (+process.env.CHEM_MAX || 60) && idle < 40) {
      if (process.env.DBG) console.log('vis', JSON.stringify((await visible()).map(v => [Math.round(v.y), v.vis, v.key.slice(0, 30)])), [...doneKeys].length);
      const cand = (await visible()).filter(x => x.vis && x.key && !doneKeys.has(x.key))[0];
      if (!cand) { const any = (await visible())[0]; await s.page.mouse.move(any ? any.x : +W / 2, +H / 2); await s.page.mouse.wheel(0, 400); await w(500); idle++; continue; }
      idle = 0; n++; doneKeys.add(cand.key);
      const rec = { unit: '', lesson: '化学第 ' + n + ' 个学入口', screens: 0, sound: [], bad: [], note: [] };
      try {
        await s.page.mouse.click(cand.x, cand.y); await w(1800);
        const title = (await s.texts()).find(t => /^学：|^课题/.test(t)) || '';
        rec.lesson += ' ' + cand.key.slice(0, 40) + ' / ' + title.slice(0, 20);
        await screens(rec);
        await s.shot(`${subj}_${n}_last`);
        // 学完点「收入知识卡册」会直接回到列表；还在学页就点「退出」；都不行才重新进入（并从头重数，已点过的不重复算）
        if ((await learnNodes()).length === 0) {
          const back = await exactNode(/^退出/);
          if (back) { await s.page.mouse.click(back[0], back[1]); await w(1800); }
          else { rec.note.push('回不到列表'); break; }
        }
      } catch (e) { rec.note.push('异常:' + String(e).slice(0, 60)); }
      report.lessons.push(rec); save();
    }
    report.planned = report.lessons.length; save(); await s.b.close(); return;
  }
  report.planned = plan.length; save();
  if (process.env.LESSON_ONLY) plan = plan.filter((_, i) => String(process.env.LESSON_ONLY).split(',').includes(String(i)));
  for (const p of plan) {
    const rec = { unit: p.unit || '', lesson: p.lesson.slice(0, 40), screens: 0, sound: [], bad: [], note: [] };
    try {
      await open();
      if (p.unit) { await s.click(p.unit); await w(900); }
      if (p.ord !== undefined) {
        if (!await openOffset(p.ord)) { rec.note.push('找不到 ' + p.lesson + '（位置 ' + Math.round(p.ord) + '）'); report.lessons.push(rec); save(); continue; }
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
