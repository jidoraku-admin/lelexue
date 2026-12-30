#!/usr/bin/env python3
"""五科每课「学、练、考」覆盖总表（总监 2026-12-30；标准见 docs/planning/mastery-audit/standard.md）。

按课列出每个核心点：有没有学习页(学)、练习题几道(练)、考试题几道(考)，缺什么、差几次作答，
并估每课首轮题数与分钟。缺口 0 才算过（--strict 有缺口退出码 1）。代码追踪，非真人验证。

数据来源：docs/data/<科>-*-kp-map.json（课、点、学、练）、apps/<科>/assets 下题库与考试 JSON（含 /exam/ 的算考试）、
docs/data/<科>-*-kp-tiers.json（了解类 aware 与并组 groups，写服务端码；有则按组合计）。
号还没对齐的科（kp-idmap 未合并）按 kp-map 一侧的号匹配考试题（化学 KP-xxx、物理 ref、英语 en.g3a.*）；语文 kp-map 没有点编码，暂无法逐点核对。
用法：python3 scripts/kpmap/mastery_coverage.py [--subject math] [--md out.md] [--strict] [--overlay 在途PR的文件目录]…
"""
import glob, json, os, re, sys, collections

MIN_PRACTICE = {'A': 3, 'B': 2}      # 首轮至少几次作答（标准 v2）
SPARE = {'A': 5, 'B': 3}             # 含备用题池：A 3+2、B 2+1
SEC_PER_Q = 25                       # 15 分钟 / 36 题 ≈ 25 秒
KEYS = re.compile(r'^(knowledgePoints?|knowledgePointsV1|knowledge_points?|kpIds?|kp_ids?|kp|knowledgePointIds?)$')

def load(p):
    # 在途 PR 的同名相对路径文件优先（它是更新版）；后一个 --overlay 覆盖前一个
    for ov in reversed(OVERLAYS):
        q = os.path.join(ov, p) if not os.path.isabs(p) else None
        if q and os.path.exists(q):
            return json.load(open(q, encoding='utf-8'))
    return json.load(open(p, encoding='utf-8'))

RETAGGED = {'math', 'chemistry', 'chinese'}   # 题库已全部按服务端码标注的科
NOEXAM = set()   # tiers 的 untested：标了「不考」的点不算考试缺口
OVERLAYS = []   # --overlay DIR：把在途 PR 的 apps/<科>/assets、docs/data（映射、tiers）按相对路径覆盖/新增后一起算

def bank_counts(sub):
    """服务端码/kp-map 码 -> (练习题数, 考试题数)，按字段名 knowledgePoints 等逐题计数。"""
    prac, exam = collections.Counter(), collections.Counter()
    def walk(o, target):
        if isinstance(o, dict):
            for k, v in o.items():
                if KEYS.match(k):
                    for x in (v if isinstance(v, list) else [v]):
                        if isinstance(x, dict): x = x.get('id')
                        if isinstance(x, str): target[x] += 1
                else: walk(v, target)
        elif isinstance(o, list):
            for x in o: walk(x, target)
    files = glob.glob(f'apps/{sub}/assets/**/*.json', recursive=True)
    seen = {os.path.basename(f) for f in files}
    for ov in OVERLAYS:   # 在途 PR 的文件按相对路径覆盖或新增（它是更新版）
        for f in glob.glob(f'{ov}/apps/{sub}/assets/**/*.json', recursive=True):
            rel = os.path.relpath(f, ov)
            files = [x for x in files if x != rel] + [f]
    for p in files:
        try: d = load(p)
        except Exception: continue
        if '/exam/' in p:
            # 只有 *-items.json 才是考试题；exam-spec、kp-list、exam-rules 只是点清单/规则，不算有题
            if p.endswith('items.json'): walk(d, exam)
        else:
            walk(d, prac)

    return prac, exam

def data_files(pattern):
    fs = {os.path.basename(f): f for f in glob.glob(pattern)}
    for ov in OVERLAYS:
        for f in glob.glob(f'{ov}/{pattern}'): fs[os.path.basename(f)] = f
    return list(fs.values())

def idmap(sub):
    m = {}
    for p in data_files(f'docs/data/{sub}-*-kp-idmap.json'):
        for e in load(p)['map']: m[e['mapId']] = e['serviceId']
    return m

def tiers(sub):
    aware, groups = set(), {}
    for p in data_files(f'docs/data/{sub}-*-kp-tiers.json'):
        d = load(p)
        aware |= set(d.get('aware', []))
        for g, v in d.get('groups', {}).items(): groups[g] = v['members']
    return aware, groups

def untested():
    out = set()
    for sub in ('math', 'chinese', 'physics', 'chemistry', 'english'):
        for p in data_files(f'docs/data/{sub}-*-kp-tiers.json'):
            out |= set(load(p).get('untested', []))
    return out

def chinese_points():
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__))))
    import chinese_kp
    cls_of = {}
    for p in data_files('docs/data/chinese-*-kp-idmap.json'):
        for e in load(p)['map']: cls_of[e['mapId']] = e.get('class', 'A')
    m = load('docs/data/chinese-g3a-lesson-kp-map.json')
    after_cards = {}
    for les_ in load('apps/chinese/assets/tongbian/g3a/chinese-after-class-items.json')['lessons']:
        after_cards[les_['lesson']] = les_.get('cards', [])
    unit_status = {}
    for u, its in m['unitItems'].items():
        for it in its: unit_status.setdefault((int(u), chinese_kp.UNIT_KIND.get(it['kind'])), it['status'])
    out = []
    for (mid, unit, _) in chinese_kp.points():
        parts = mid.split('.')
        les, tail = parts[3], parts[4] if len(parts) > 4 else parts[3]
        learn = True
        if tail.startswith('ac') and tail[2:].isdigit():
            key = str(int(les[1:])) if les[0] == 'l' else 'g' + str(int(les[1:]))
            try:
                it = m['lessons'][key]['afterClassItems'][int(tail[2:]) - 1]
                learn = it['status'] == 'covered'
                # 不能只信 kp-map 自己写的「已覆盖」：productIds 指向的课后题卡片要在 App 数据里真有，且讲法非空
                for pid_ in it.get('productIds', []):
                    mm = re.match(r'after-class-l(\d+)#card(\d+)$', pid_)
                    if mm:
                        cards = after_cards.get(int(mm.group(1)), [])
                        k = int(mm.group(2)) - 1
                        if k >= len(cards) or not str(cards[k].get('method', '')).strip():
                            learn = False
            except Exception: learn = False
        elif les == 'unit':
            learn = unit_status.get((unit, tail), 'covered') == 'covered'
        out.append((f"第{unit}单元 {les}", mid, tail, cls_of.get(mid, 'A'), learn, None, [mid]))
    return out

def points(sub):
    """每个点：(课, 号, 名, 类, 学?, 练数或None, 考试匹配键列表)"""
    out = []
    if sub == 'math':
        d = load('docs/data/math-g3a-lesson-kp-map.json')
        for u in d['units']:
            for l in u['lessons']:
                for x in l.get('points', []):
                    out.append((f"{u['unit']}.{l['lesson']}", x['kp'], x['name'], 'A', bool(x.get('learn')), None, [x['kp']]))
                for g in l.get('gaps', []):  # 教材有而产品没有：算缺口（须补学习页）
                    out.append((f"{u['unit']}.{l['lesson']}", 'gap:' + str(g.get('ref')), g['name'], 'A', False, 0, []))
    elif sub == 'chemistry':
        d = load('docs/data/chemistry-g9a-kp-map.json')
        for l in d['lessons']:
            for k in l['kps']:
                if k.get('gap'): learn, q = False, 0
                else:
                    learn = bool(k['product'].get('learn'))
                    q = sum(1 for c in k.get('content_ids', []) if c.startswith('quiz:'))
                out.append((l['title'], k['id'], k['text'][:20], k.get('kp_class', 'A'), learn, q, [k['id']]))
    elif sub == 'physics':
        d = load('docs/data/physics-g8a-lesson-kp-map.json')
        for c in d['chapters']:
            for l in c['lessons']:
                for x in l['points']:
                    cls = 'C' if x.get('kind') == 'extension' else 'A'
                    out.append((f"{c['chapter']}.{l['lesson']}", x['ref'], x['name'][:20], cls, bool(x.get('learn')), x.get('questionCount', len(x.get('questions', []))), [x['ref']]))
                for g in l.get('gaps', []):
                    out.append((f"{c['chapter']}.{l['lesson']}", 'gap:' + str(g.get('ref')), str(g.get('name', ''))[:20], 'A', False, 0, []))
    elif sub == 'english':
        d = load('docs/data/english-pep-g3a-lesson-kp-map.json')
        for u in d['units']:
            for p in u['parts']:
                for x in p.get('points', []):
                    cls = x.get('class', 'A')
                    q = sum(len(v) if isinstance(v, list) else 1 for v in (x.get('practice') or {}).values())
                    out.append((f"{u['unit']}{p['part']}", x['id'], x['name'][:20], cls, bool(x.get('study')), q, [x['id']]))
    return out

def exam_key(sub, keys, exam):
    n = 0
    for k in keys:
        for e, c in exam.items():
            tail = e.split('.', 3)[-1] if e.count('.') >= 3 else e
            if e == k or (sub == 'chemistry' and e.endswith('.' + k)) or (sub == 'physics' and e.endswith('.' + k.replace('.', '_'))):
                n += c
    return n

def run(sub):
    NOEXAM.clear(); NOEXAM.update(untested())
    pts = chinese_points() if sub == 'chinese' else points(sub)
    prac, exam = bank_counts(sub)
    aware, groups = tiers(sub)
    imap = idmap(sub)   # 有映射：kp-map 号换成服务端码，练习题数按题库里该服务端码数
    rows, lessons = [], collections.OrderedDict()
    for (les, pid, name, cls, learn, q, ekeys) in pts:
        sid = imap.get(pid)
        if sid:
            ekeys = ekeys + [sid]
            # 题库已按服务端码重标的科（数学、化学）只数题库；其余科题库还没重标，取题库与 kp-map 一侧较大者
            q = prac.get(sid, 0) if sub in RETAGGED else max(prac.get(sid, 0), q or 0)
            pid = sid
        if q is None: q = prac.get(pid, 0)
        e = exam_key(sub, ekeys, exam)
        if pid in aware: cls = 'C'
        need = []
        if not learn: need.append('缺学习页')
        if cls in MIN_PRACTICE:
            if q < SPARE[cls]: need.append(f'练习题差 {SPARE[cls] - q} 道（含备用）')
            if e < 1 and pid not in NOEXAM: need.append('考试无题')
        rows.append([les, pid, name, cls, learn, q, e, need])
        L = lessons.setdefault(les, {'pts': 0, 'q': 0, 'gap': 0})
        L['pts'] += 1
        L['gap'] += 1 if need else 0
    # 并组：组内每个点至少 1 次、合计 >= 5 次即算练习够；考试只要组内有一道。组内点的「练习题差」「考试无题」不再单独算。
    by = {r[1]: r for r in rows}
    for gid, members in groups.items():
        mem = [by[m] for m in members if m in by]
        if not mem: continue
        tot, tot_e = sum(r[5] for r in mem), sum(r[6] for r in mem)
        ok_p = tot >= 5 and all(r[5] >= 1 for r in mem)
        for r in mem:
            r[7] = [n for n in r[7] if not (n.startswith('练习题差') and ok_p) and not (n == '考试无题' and tot_e >= 1)]
            if not ok_p and not any(n.startswith('练习题差') for n in r[7]):
                r[7].append(f'整组练习合计 {tot} 次，不足 5 或有点没问到')
    for l in lessons.values(): l['gap'] = 0
    for r in rows:
        if r[7]: lessons[r[0]]['gap'] += 1
    # 首轮题量估算（口径：并组按每组 5 次计，了解类（C 或 tiers aware）按 1 次，其余 A 3、B 2）：
    ingroup = {}
    for gid, members in groups.items():
        for m in members: ingroup[m] = gid
    done_groups = set()
    for r in rows:
        les, pid, cls = r[0], r[1], r[3]
        gid = ingroup.get(pid)
        if gid is not None:
            if gid in done_groups: continue   # 一组只在第一个成员所在课计一次
            done_groups.add(gid); n = 5
        elif cls == 'C': n = 1
        else: n = MIN_PRACTICE.get(cls, 1)
        lessons[les]['q'] += n
    return rows, lessons

def main(argv):
    only = argv[argv.index('--subject') + 1] if '--subject' in argv else None
    OVERLAYS.extend(argv[i + 1] for i, a in enumerate(argv) if a == '--overlay')
    md = argv[argv.index('--md') + 1] if '--md' in argv else None
    lines, total_gap = ['# 五科每课「学、练、考」覆盖总表（脚本生成）', '', '代码追踪，非真人验证。缺口 0 才算过。', ''], 0
    for sub in ('math', 'chinese', 'physics', 'chemistry', 'english'):
        if only and sub != only: continue
        r = run(sub)
        rows, lessons = r
        gaps = [x for x in rows if x[7]]
        total_gap += len(gaps)
        over = [k for k, v in lessons.items() if v['q'] > 36]
        n_l = sum(1 for x in gaps if '缺学习页' in '；'.join(x[7]))
        n_p = sum(1 for x in gaps if '练习题差' in '；'.join(x[7]))
        n_e = sum(1 for x in gaps if '考试无题' in '；'.join(x[7]))
        lines += [f'## {sub}：{len(rows)} 点，{len(lessons)} 课；缺口点 {len(gaps)}（缺学习页 {n_l}、练习不足 {n_p}、考试无题 {n_e}）；首轮估题超 36 的课 {len(over)}', '',
                  '| 课 | 点数 | 首轮估题 | 估分钟 | 缺口点 |', '|---|---|---|---|---|']
        for k, v in lessons.items():
            lines.append(f"| {k} | {v['pts']} | {v['q']} | {v['q'] * SEC_PER_Q / 60:.0f} | {v['gap']} |")
        lines += ['', '缺口明细（前 30 条）：', '']
        for (les, pid, name, cls, learn, q, e, need) in gaps[:30]:
            lines.append(f"- {les} {pid} {name}（{cls}；练 {q}、考 {e}）：{'；'.join(need)}")
        lines.append('')
    out = '\n'.join(lines)
    if md: open(md, 'w', encoding='utf-8').write(out + '\n')
    print(out[:6000])
    return 1 if (total_gap and '--strict' in argv) else 0

if __name__ == '__main__':
    sys.exit(main(sys.argv))
