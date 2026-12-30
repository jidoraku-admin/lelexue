import json,sys
o=json.load(open(sys.argv[1]));n=json.load(open(sys.argv[2]))
def norm(ts): return sorted({t for t in ts if '\n' not in t})
bad=0
for w,d in (('旧',o),('新',n)):
    if not d.get('opened'):
        print(f'**无效：{w}版页面没有正常打开（首页文字不足、某科 0 条文字或 localStorage 为空），不能算一致**'); sys.exit(1)
    for k,v in d['subjects'].items():
        if len(norm(v['texts']))==0:
            print(f'**无效：{w}版 {k} 入口页 0 条文字**'); sys.exit(1)
for k in o['subjects']:
    a,b=norm(o['subjects'][k]['texts']),norm(n['subjects'][k]['texts'])
    lost=[t for t in a if t not in b]; add=[t for t in b if t not in a]
    print(f'## {k}: 旧 {len(a)} 条，新 {len(b)} 条；旧有新无 {len(lost)}，新有旧无 {len(add)}')
    if lost: bad+=1
    for t in lost: print('   - 旧有新无（可能丢内容，需核对）：',t[:90])
    for t in add: print('   + 新增（新版多出内容，允许）：',t[:90])
print('页面异常 旧',o['errors'][:2],'新',n['errors'][:2])
print('localStorage 键 旧', len(o['localStorageKeys']),'新', len(n['localStorageKeys']), '新增:', [k for k in n['localStorageKeys'] if k not in o['localStorageKeys']], '丢失:', [k for k in o['localStorageKeys'] if k not in n['localStorageKeys']])
print('结论：','全部一致或仅新增' if bad==0 else f'{bad} 个科目旧有新无，需核对')
sys.exit(1 if bad else 0)
