#!/usr/bin/env python3
"""五科每课「学、练、考」覆盖总表（总监 2026-12-30；标准见 docs/planning/mastery-audit/standard.md）。

按课列出每个核心点：有没有学习页(学)、练习题几道(练)、考试题几道(考)，缺什么、差几次作答，
并估每课首轮题数与分钟。缺口 0 才算过（--strict 有缺口退出码 1）。代码追踪，非真人验证。

数据来源：docs/data/<科>-*-kp-map.json（课、点、学、练）、apps/<科>/assets 下题库与考试 JSON（含 /exam/ 的算考试）、
docs/data/<科>-*-kp-tiers.json（了解类 aware 与并组 groups，写服务端码；有则按组合计）。
号还没对齐的科（kp-idmap 未合并）按 kp-map 一侧的号匹配考试题（化学 KP-xxx、物理 ref、英语 en.g3a.*）；语文 kp-map 没有点编码，暂无法逐点核对。
用法：python3 scripts/kpmap/mastery_coverage.py [--subject math] [--md out.md] [--strict]
"""
import glob, json, os, re, sys, collections

MIN_PRACTICE = {'A': 3, 'B': 2}      # 首轮至少几次作答（标准 v2）
SPARE = {'A': 5, 'B': 3}             # 含备用题池：A 3+2、B 2+1
SEC_PER_Q = 25                       # 15 分钟 / 36 题 ≈ 25 秒
KEYS = re.compile(r'^(knowledgePoints?|knowledge_points?|kpIds?|kp_ids?|kp|knowledgePointIds?)$')

def load(p):
    return json.load(open(p, encoding='utf-8'))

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
    for p in glob.glob(f'apps/{sub}/assets/**/*.json', recursive=True):
        try: d = load(p)
        except Exception: continue
        walk(d, exam if '/exam/' in p else prac)
    return prac, exam

def tiers(sub):
    aware, groups = set(), {}
    for p in glob.glob(f'docs/data/{sub}-*-kp-tiers.json'):
        d = load(p)
        aware |= set(d.get('aware', []))
        for g, v in d.get('groups', {}).items(): groups[g] = v['members']
    return aware, groups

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
    if sub == 'chinese':
        return None
    pts = points(sub)
    prac, exam = bank_counts(sub)
    aware, groups = tiers(sub)
    rows, lessons = [], collections.OrderedDict()
    for (les, pid, name, cls, learn, q, ekeys) in pts:
        if q is None: q = prac.get(pid, 0)
        e = exam_key(sub, ekeys, exam)
        if pid in aware: cls = 'C'
        need = []
        if not learn: need.append('缺学习页')
        if cls in MIN_PRACTICE:
            if q < SPARE[cls]: need.append(f'练习题差 {SPARE[cls] - q} 道（含备用）')
            if e < 1: need.append('考试无题')
        rows.append((les, pid, name, cls, learn, q, e, need))
        L = lessons.setdefault(les, {'pts': 0, 'q': 0, 'gap': 0})
        L['pts'] += 1
        if cls in MIN_PRACTICE: L['q'] += min(q, MIN_PRACTICE[cls])
        L['gap'] += 1 if need else 0
    return rows, lessons

def main(argv):
    only = argv[argv.index('--subject') + 1] if '--subject' in argv else None
    md = argv[argv.index('--md') + 1] if '--md' in argv else None
    lines, total_gap = ['# 五科每课「学、练、考」覆盖总表（脚本生成）', '', '代码追踪，非真人验证。缺口 0 才算过。', ''], 0
    for sub in ('math', 'chinese', 'physics', 'chemistry', 'english'):
        if only and sub != only: continue
        r = run(sub)
        if r is None:
            lines += [f'## {sub}', '- kp-map 没有点编码，暂无法逐点核对（等 CH-240 编号）。', '']
            continue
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
