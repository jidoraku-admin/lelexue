import json,sys
o=json.load(open(sys.argv[1]));n=json.load(open(sys.argv[2]))
def norm(ts): return sorted({t for t in ts if '\n' not in t})
bad=0
for k in o['subjects']:
    a,b=norm(o['subjects'][k]['texts']),norm(n['subjects'][k]['texts'])
    lost=[t for t in a if t not in b]; add=[t for t in b if t not in a]
    print(f'## {k}: 旧 {len(a)} 条，新 {len(b)} 条；旧有新无 {len(lost)}，新有旧无 {len(add)}')
    for t in lost: print('   - 旧有新无：',t[:90])
    for t in add: print('   + 新有旧无：',t[:90])
print('页面异常 旧',o['errors'][:2],'新',n['errors'][:2])
print('localStorage 键 旧', len(o['localStorageKeys']),'新', len(n['localStorageKeys']), '新增:', [k for k in n['localStorageKeys'] if k not in o['localStorageKeys']], '丢失:', [k for k in o['localStorageKeys'] if k not in n['localStorageKeys']])
