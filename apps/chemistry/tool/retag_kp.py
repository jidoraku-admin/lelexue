#!/usr/bin/env python3
"""C-IN-316：把现有题/玩法关卡从 65 个粗编码细分到 kp-idmap 的 203 个新编码。

用法：python3 apps/chemistry/tool/retag_kp.py [--apply]
  不带 --apply：只出报告（docs/planning/mastery-audit/chemistry-kp-retag.md）和对照表
  带 --apply：把 knowledgePointId 改写进 assets/rj/g9a/data/*.json，并重写 catalog 的 points
依据：kp-map 的 content_ids（quiz:题号 直接链接）→ 否则在同课的点里按关键词/字面重合打分 →
并列或低分记为「拿不准」，保留该课里原来拥有这个粗编码的点，并列入报告。
"""
import glob, json, os, re, sys, collections

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
D = os.path.join(ROOT, 'apps/chemistry/assets/rj/g9a/data/')
PFX = 'chemistry.g9.v1.'

def load(p): return json.load(open(p, encoding='utf-8'))

kpmap = load(os.path.join(ROOT, 'docs/data/chemistry-g9a-kp-map.json'))
idmap = {e['mapId']: e['serviceId'] for e in load(os.path.join(ROOT, 'docs/data/chemistry-g9a-kp-idmap.json'))['map']}
catalog = load(D + 'chemistry_catalog.json')
CN = {'一': 1, '二': 2, '三': 3, '四': 4, '五': 5, '六': 6, '七': 7}

# ---- 每个点所属目录课 ----
kps = {}
for kl in kpmap['lessons']:
    m = re.search(r'第(.)单元', kl['title'])
    unit = 'u%02d' % (CN[m.group(1)] if m else 1)
    for k in kl['kps']:
        votes = collections.Counter()
        for x in k['content_ids']:
            mm = re.match(r'(?:learn|quiz):(?:lq-)?(u\d\d)[.-](\w+?)[#-]', x)
            if mm: votes[mm.group(1) + '.' + mm.group(2)] += 1
        kps[k['id']] = {'unit': unit, 'text': k['text'], 'kw': k.get('kw', []), 'votes': votes,
                        'quiz': {x[5:] for x in k['content_ids'] if x.startswith('quiz:')}, 'cls': k.get('kp_class'),
                        'lessonTitle': kl['title'], 'service': idmap[k['id']]}
# 点的所属课：内容链接多数票；无内容的点（gap）按 kp-map 课名对目录课名
def match_catalog(title, unit):
    t = re.sub(r'^第.单元\s*|^绪论\s*', '', title)
    for l in catalog['lessons']:
        if l['id'].startswith(unit) and l['title'].replace(' ', '')[:8] == t.replace(' ', '')[:8]: return l['id']
    for l in catalog['lessons']:
        if l['id'].startswith(unit) and l['title'].replace(' ', '')[3:9] in t.replace(' ', ''): return l['id']
    return None
for kid, k in kps.items():
    k['lesson'] = k['votes'].most_common(1)[0][0] if k['votes'] else match_catalog(k['lessonTitle'], k['unit'])
    if k['lesson'] is None: k['lesson'] = k['unit'] + '.l1'
svc2kp = {k['service']: kid for kid, k in kps.items()}

# ---- 取各数据文件里挂编码的对象 ----
def objects(path):
    s = open(path, encoding='utf-8').read()
    out = []  # (start,end,obj)
    for m in re.finditer(r'"knowledgePointId"\s*:\s*"([^"]+)"', s):
        # 向外找包含它的 {...}
        depth = 0; i = m.start(); a = None
        while i >= 0:
            c = s[i]
            if c == '}': depth += 1
            elif c == '{':
                if depth == 0: a = i; break
                depth -= 1
            i -= 1
        depth = 0; j = a; instr = False; esc = False
        while j < len(s):
            c = s[j]
            if instr:
                if esc: esc = False
                elif c == '\\': esc = True
                elif c == '"': instr = False
            else:
                if c == '"': instr = True
                elif c == '{': depth += 1
                elif c == '}':
                    depth -= 1
                    if depth == 0: break
            j += 1
        out.append((a, j + 1, m.group(1), json.loads(s[a:j + 1])))
    return s, out

def texts(o):
    if isinstance(o, str): return [o]
    if isinstance(o, dict): return [t for k, v in o.items() if k not in ('id', 'knowledgePointId', 'level') for t in texts(v)]
    if isinstance(o, list): return [t for v in o for t in texts(v)]
    return []

def bigrams(s):
    s = re.sub(r'[^\u4e00-\u9fffA-Za-z0-9]', '', s)
    return {s[i:i + 2] for i in range(len(s) - 1)}

def score(txt, k):
    sc = sum(5 for w in k['kw'] if w and w in txt)
    kb = bigrams(k['text'])
    if kb: sc += 6.0 * len(kb & bigrams(txt)) / len(kb)
    return sc

report = collections.OrderedDict()  # (file,id) -> dict
files = sorted(glob.glob(D + 'chemistry_*.json')) + [D + 'unit1_drop.json', D + 'unit1_drop_level2.json', D + 'unit1_match.json']
plan = {}
for f in files:
    s, objs = objects(f)
    for a, b, old, o in objs:
        oid = o.get('id', '?')
        if not old.startswith(PFX): continue
        oldshort = old[len(PFX):]
        unit = oldshort.split('.')[0]
        # 候选：原先拥有这个粗编码的目录课里的点
        owner = [l['id'] for l in catalog['lessons'] if oldshort in (l.get('points') or [])]
        cands = [kid for kid, k in kps.items() if k['lesson'] in owner] or [kid for kid, k in kps.items() if k['unit'] == unit]
        linked = [kid for kid, k in kps.items() if oid in k['quiz'] and kid in cands]  # 跨课链接视为噪声
        txt = ' '.join(texts(o))
        how = ''
        if len(linked) == 1: pick, how = linked[0], '题号直接链接'
        else:
            pool = linked if linked else cands
            scored = sorted(((score(txt, kps[kid]), kid) for kid in pool), reverse=True)
            best = scored[0]
            second = scored[1][0] if len(scored) > 1 else -1
            keep = svc2kp.get(old)
            if best[0] <= 0 or (best[0] - second < 0.5 and keep in pool):
                pick, how = (keep if keep in pool else best[1]), '拿不准：沿用原编码或取首位'
            else:
                pick, how = best[1], ('多点链接择优' if linked else '关键词择优')
            if best[0] - second < 0.5 and how != '拿不准：沿用原编码或取首位': how += '（分差小）'
        plan[(os.path.basename(f), a, b)] = (old, kps[pick]['service'], pick, how, oid, o.get('level'))
        report[(os.path.basename(f), oid, a)] = {'old': oldshort, 'new': kps[pick]['service'][len(PFX):], 'kp': pick, 'how': how, 'level': o.get('level'), 'text': txt[:30]}

# ---- 统计 ----
byhow = collections.Counter(v['how'].split('（')[0] for v in report.values())
per = collections.Counter(v['kp'] for v in report.values())
print('对象', len(report), dict(byhow), '有题的点', len(per), '/ 203')
if '--report' in sys.argv or '--apply' in sys.argv:
    json.dump({'summary': dict(byhow), 'items': [dict(file=k[0], id=k[1], **v) for k, v in report.items()]},
              open('/tmp/retag.json', 'w'), ensure_ascii=False, indent=1)
if '--apply' in sys.argv:
    for f in files:
        name = os.path.basename(f)
        s = open(f, encoding='utf-8').read()
        edits = sorted(((a, b, v) for (n, a, b), v in plan.items() if n == name), reverse=True)
        for a, b, v in edits:
            seg = s[a:b]
            seg2 = re.sub(r'("knowledgePointId"\s*:\s*")[^"]+(")', lambda m: m.group(1) + v[1] + m.group(2), seg, count=1)
            s = s[:a] + seg2 + s[b:]
        open(f, 'w', encoding='utf-8').write(s)
    # ---- 目录：knowledgePoints / points / coversLevels 文本改写（保持原有排版）----
    cpath = D + 'chemistry_catalog.json'
    cs = open(cpath, encoding='utf-8').read()
    short = lambda sid: sid[len(PFX):]
    allk = sorted(kps.values(), key=lambda k: k['service'])
    kpblock = ',\n'.join('    {"id": "%s", "title": %s}' % (short(k['service']), json.dumps(k['text'], ensure_ascii=False)) for k in allk)
    cs = re.sub(r'("knowledgePoints": \[\n).*?(\n  \])', lambda m: m.group(1) + kpblock + m.group(2), cs, count=1, flags=re.S)
    old_cover = {}
    for l in catalog['lessons']:
        mine = sorted(short(k['service']) for k in kps.values() if k['lesson'] == l['id'])
        if not (mine or l.get('points')): continue
        old = json.dumps(l['points'], ensure_ascii=False) if l.get('points') is not None else None
        # points 行：在该课对象内替换第一个 "points": [...]
        i = cs.index('"id": "%s"' % l['id'])
        m = re.compile(r'"points": \[[^\]]*\]').search(cs, i)
        cs = cs[:m.start()] + '"points": ' + json.dumps(mine, ensure_ascii=False) + cs[m.end():]
        cov = l.get('coversLevels')
        if cov:
            newcov = {}
            for oldk, lv in cov.items():
                fine = {short(v[1]) for v in plan.values() if short(v[0]) == oldk} if False else {short(v[1]) for v in plan.values() if v[0][len(PFX):] == oldk and short(v[1]) in mine}
                for fk in sorted(fine): newcov[fk] = sorted(set(newcov.get(fk, [])) | set(lv))
            m = re.compile(r'"coversLevels": \{[^}]*\}').search(cs, i)
            cs = cs[:m.start()] + '"coversLevels": ' + json.dumps(newcov, ensure_ascii=False) + cs[m.end():]
    # 实践活动课没有自己的知识点：points 取其练一练关卡细分后落到的点（保证 ownsPoint 成立）
    for l in catalog['lessons']:
        fix = {'u02.x1': ['u02.k006'], 'u07.x6': ['u07.k008', 'u07.k018']}.get(l['id'])
        if fix:
            i = cs.index('"id": "%s"' % l['id']); m = re.compile(r'"points": \[[^\]]*\]').search(cs, i)
            cs = cs[:m.start()] + '"points": ' + json.dumps(fix) + cs[m.end():]
    open(cpath, 'w', encoding='utf-8').write(cs)
    # 旧编码 → 新编码（只列新编出来的细点，不含任何旧编码本身）：旧进度据此继承
    oldids = {v[0] for v in plan.values()}
    split = collections.defaultdict(set)
    for v in plan.values():
        if v[1] != v[0] and v[1] not in oldids: split[v[0]].add(v[1])
    json.dump({'schema': 1, 'note': '旧粗编码 → 细分后的新编码；旧进度（作答与掌握）一次性继承到新编码，见 ChemistryScoring.restore',
               'split': {k: sorted(v) for k, v in sorted(split.items())}},
              open(D + 'kp-legacy-split.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    open(D + 'kp-legacy-split.json', 'a').write('\n')
    print('catalog 已改写；旧编码 %d 个有新细点，共 %d 个新编码' % (len(split), sum(len(v) for v in split.values())))
