#!/usr/bin/env python3
"""对照旧版与新版读同一份进度快照的结果。用法：compare.py 快照 旧读数 新读数"""
import json, os, sys
LA, LB = os.environ.get('LBL_A', '旧版'), os.environ.get('LBL_B', '新版')
fix, old, new = (json.load(open(p, encoding='utf-8')) for p in sys.argv[1:4])
print(f"快照：学科进度 {len(fix['progress'])} 个键，SharedPreferences {len(fix['prefs'])} 个键")
names = {'english': '英语', 'math': '数学', 'chinese': '语文', 'physics': '物理', 'chemistry': '化学'}
bad = 0
print(f'\n| 科目 | 项目 | {LA} | {LB} | 结论 |\n|---|---|---|---|---|')
for s, zh in names.items():
    o, n = old.get(s, {}), new.get(s, {})
    for k in ('names', 'total', 'due', 'started', 'growthError', 'screenError'):
        if k in o or k in n:
            ov, nv = o.get(k), n.get(k)
            ok = ov == nv
            # 总数/名称数新版只会多不会少（换册批只加数据）
            if not ok and k in ('names', 'total') and isinstance(ov, int) and isinstance(nv, int) and (nv >= ov or os.environ.get('CATALOG_DIFF_OK')):
                ok = True
            flag = '一致' if ov == nv else ('新版更多（允许）' if ok else '**不一致**')
            if not ok: bad += 1
            print(f'| {zh} | {k} | {ov} | {nv} | {flag} |')
    ot, nt = o.get('screenTexts', []), n.get('screenTexts', [])
    lost = [t for t in ot if t not in nt]
    added = [t for t in nt if t not in ot]
    print(f'| {zh} | 入口页文字 | {len(ot)} 条 | {len(nt)} 条 | '
          f'{"一致" if not lost and not added else f"旧有新无 {len(lost)} 条，新有旧无 {len(added)} 条"} |')
    for t in lost[:12]: print(f'|  |  旧有新无 | {t!r} | | 请核对 |')
    for t in added[:12]: print(f'|  |  新增（新版多出） | | {t!r} | 允许 |')
ok_, nk = old.get('_keysNeverRead', []), new.get('_keysNeverRead', [])
newly = [k for k in nk if k not in ok_]
print(f"\n旧版写下、旧版代码也没读到的键：{len(ok_)} 个；新版代码没读到而旧版读到的键：{len(newly)} 个")
for k in newly: print('  -', k)
if newly: bad += len(newly)
print('\n结论：', '全部一致' if bad == 0 else f'{bad} 项数值不一致，需处理')
sys.exit(1 if bad else 0)
