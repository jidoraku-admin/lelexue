#!/usr/bin/env python3
"""题库知识点号检查（五科通用，总监 2026-12-30）。

扫 apps/<科>/assets 下所有 JSON 中名为 knowledgePoint(s)/kpId(s)/kp 的字段，核对：
 ① 每个号符合服务端格式 <科>.g<N>.v[12].uNN.kNNN；
 ② 若 docs/data/<科>-*-kp-idmap.json 存在，号必须是其中的 serviceId（数学 kp-map 的点本身就是服务端码，用 kp-map 代替）。
默认只报告（退出码 0）；--strict 有问题时退出码 1。
用法：python3 scripts/kpmap/check_bank_kp_ids.py [--strict] [--subject math]
"""
import glob, json, os, re, sys, collections

STD = re.compile(r'^(math|chinese|physics|chemistry|english)\.g\d{1,2}\.v[12]\.u\d{2}\.k\d{3}$')
KEYS = re.compile(r'^(knowledgePoints?|knowledge_points?|kpIds?|kp_ids?|kp|knowledgePointIds?)$')
ID = re.compile(r'^[a-z]+\.g\d|^zh\.|^en\.')

def service_ids(sub):
    ids = set()
    for p in glob.glob(f'docs/data/{sub}-*-kp-idmap.json'):
        ids |= {e['serviceId'] for e in json.load(open(p, encoding='utf-8'))['map']}
    if sub == 'math':
        for p in glob.glob('docs/data/math-g3a-lesson-kp-map.json'):
            d = json.load(open(p, encoding='utf-8'))
            for u in d['units']:
                for l in u['lessons']:
                    ids |= {x['kp'] for x in l.get('points', [])}
    return ids

def walk(o, out):
    if isinstance(o, dict):
        for k, v in o.items():
            if KEYS.match(k):
                for x in (v if isinstance(v, list) else [v]):
                    if isinstance(x, dict): x = x.get('id')
                    if isinstance(x, str) and ID.match(x): out[x] += 1
            else: walk(v, out)
    elif isinstance(o, list):
        for x in o: walk(x, out)

def main(argv):
    only = argv[argv.index('--subject') + 1] if '--subject' in argv else None
    bad_total = 0
    for sub in ('math', 'chinese', 'physics', 'chemistry', 'english'):
        if only and sub != only: continue
        known = service_ids(sub)
        files = collections.defaultdict(collections.Counter)
        for p in glob.glob(f'apps/{sub}/assets/**/*.json', recursive=True):
            try: d = json.load(open(p, encoding='utf-8'))
            except Exception: continue
            walk(d, files[p])
        fmt, notin, ok = collections.defaultdict(set), collections.defaultdict(set), set()
        for p, c in files.items():
            for i in c:
                if not STD.match(i): fmt[p].add(i)
                elif known and i not in known: notin[p].add(i)
                else: ok.add(i)
        n = sum(len(v) for v in fmt.values()) + sum(len(v) for v in notin.values())
        bad_total += n
        print(f'== {sub}：合格 {len(ok)} 个号；格式不符 {sum(len(v) for v in fmt.values())}；格式对但不在映射/清单 {sum(len(v) for v in notin.values())}' + ('' if known else '（该科暂无映射文件，只查格式）'))
        for p, s in sorted(fmt.items())[:5]: print(f'  格式不符 {p}：{len(s)} 个，例 {sorted(s)[:3]}')
        if len(fmt) > 5: print(f'  …另有 {len(fmt) - 5} 个文件格式不符')
        for p, s in sorted(notin.items())[:5]: print(f'  不在映射 {p}：{len(s)} 个，例 {sorted(s)[:3]}')
        if len(notin) > 5: print(f'  …另有 {len(notin) - 5} 个文件不在映射')
    return 1 if (bad_total and '--strict' in argv) else 0

if __name__ == '__main__':
    sys.exit(main(sys.argv))
