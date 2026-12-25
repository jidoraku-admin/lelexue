# 全量验证 build 类题型：expr_order 重算、sum_pick 框选、place_value、line_clear、tile_area、B4 条块、测量、展开图折叠
import json,glob,os,itertools
D='/home/user/lelexue/apps/math/assets/pep/g3a/data/'
L=lambda n: json.load(open(D+n))['items']
cnt=0
def bad(*a): print('BAD',*a)
# ---- expr
ops={'+':lambda a,b:a+b,'-':lambda a,b:a-b,'×':lambda a,b:a*b,'÷':lambda a,b:a/b if b and a%b==0 else None}
def run(tokens,order):
    nums=[int(t) for t in tokens[0::2]]; op=tokens[1::2]
    # positions: operator i joins group of operand i and i+1
    grp=list(range(len(nums))); val=nums[:]; res=[]
    def find(i): return grp[i]
    for o in order:
        a=grp[o]; b=grp[o+1]
        v=ops[op[o]](val[a],val[b])
        if v is None or v<0: return None
        for k in range(len(grp)):
            if grp[k]==b: grp[k]=a
        val[a]=v; res.append(v)
    return res
for it in L('math-g3-unit02-expr-items.json'):
    cnt+=1
    r=run(it['tokens'],it['order'])
    if r!=it['steps']: bad(it['id'],'steps',r,it['steps'])
    for eo in it.get('equivalentOrders',[]):
        r2=run(it['tokens'],eo)
        if not r2 or r2[-1]!=it['steps'][-1]: bad(it['id'],'equiv',eo,r2)
    # precedence check
    t=it['tokens']; op=t[1::2]; order=it['order']; par=it.get('parens')
    done=set()
    for pos,o in enumerate(order):
        hi=op[o] in '×÷'
        inpar = bool(par) and par['start']<=o<par['end']
        pending=[k for k in range(len(op)) if k not in done and k!=o]
        for k in pending:
            kin = bool(par) and par['start']<=k<par['end']
            khi=op[k] in '×÷'
            # k should come before o if k is in parens and o is not, or (same paren status and k higher precedence and ... )
            if kin and not inpar: bad(it['id'],'paren-order',o,k)
            if kin==inpar and khi and not hi and not it.get('equivalentOrders'): bad(it['id'],'prec',o,k)
        done.add(o)
print('expr items',len(L('math-g3-unit02-expr-items.json')))
# ---- sum_pick
for u in (2,3,4):
    for it in L(f'math-g3-unit0{u}-sum-pick-items.json'):
        cnt+=1
        rows=it['rows']; used=set(); T=it['target']
        if len(it['solution'])<it['needGroups']: bad(it['id'],'needGroups')
        for r0,c0,r1,c1 in it['solution']:
            s=sum(rows[r][c] for r in range(r0,r1+1) for c in range(c0,c1+1))
            if s!=T: bad(it['id'],'sum',s,T)
            for r in range(r0,r1+1):
                for c in range(c0,c1+1):
                    if (r,c) in used: bad(it['id'],'overlap')
                    used.add((r,c))
        print(it['id'].split('.')[-1],'target',T,'need',it['needGroups'],'sol',len(it['solution']),'| prompt:',it['prompt'],'| learned:',it['learned'])
# ---- place value
for it in L('math-g3-unit04-place-value-items.json'):
    cnt+=1
    a,b=it['multiplicand'],it['multiplier']; p=a*b
    dig=lambda x:[int(c) for c in str(x)[::-1]]
    tg=dig(p); 
    if it['target']!=tg[:len(it['target'])] and it['target']!=tg: bad(it['id'],'target',it['target'],p)
    bl=dig(a)
    if it['blocksPerPlace']!=bl: bad(it['id'],'blocks',it['blocksPerPlace'],a)
    carry=[i for i,x in enumerate(bl) if x*b>=10]
    print(it['id'].split('.')[-1],a,'×',b,'=',p,'carry',it['carryPlaces'],'calc',carry,'|',it['prompt'])
    if sorted(it['carryPlaces'])!=carry: bad(it['id'],'carryPlaces',it['carryPlaces'],carry)
# ---- line clear
for it in L('math-g3-unit04-line-clear-items.json'):
    cnt+=1
    if sum(it['rows'])!=sum(it['pieces']): bad(it['id'],'sum')
    print(it['id'].split('.')[-1],it['rows'],it['pieces'],it['prompt'])
# ---- tile
for it in L('math-g3-unit04-tile-items.json'):
    cnt+=1
    t=sum(r.count('#') for r in it['target']); ps=sum(r.count('#') for p in it['pieces'] for r in p['shape'])
    print(it['id'].split('.')[-1],'cells',t,ps,it['prompt'],it['target'],[p['shape'] for p in it['pieces']])
    if t!=ps: bad(it['id'],'cells')
# ---- B4
for it in L('math-g3-unit03-build-items.json'):
    cnt+=1
    print(it['id'].split('.')[-1],it['targetMm'],it['allowedUnits'],it['prompt'],'|',it['hint'])
for it in L('math-g3-unit03-ruler-items.json'):
    cnt+=1; print(it['id'].split('.')[-1],it['objectName'],it['objectMm'],it['rulerMm'],it['allowedUnits'],it['tolerance'],it['prompt'],'|',it['hint'])
for it in L('math-g3-unit03-measure-items.json'):
    cnt+=1; print(it['id'].split('.')[-1],it['objectName'],it['objectG'],it['weightSteps'],it.get('tolerance'),it['prompt'],'|',it['hint'])
print('build items',cnt)

# ---- 展开图折叠（滚骰子法）
import itertools
def fold(layout, fixed):
    cells={(c['row'],c['col']):c['piece'] for c in layout}
    pos={v:k for k,v in cells.items()}
    # die state: faces dict bottom/top/N/S/E/W -> label (die's own label = own face id)
    st={'bottom':'B','top':'T','N':'N','S':'S','E':'E','W':'W'}
    res={}; seen={pos[fixed]}
    def roll(st,d):
        b,t,n,s,e,w=[st[k] for k in('bottom','top','N','S','E','W')]
        if d=='E': return dict(bottom=e,top=w,N=n,S=s,E=t,W=b)
        if d=='W': return dict(bottom=w,top=e,N=n,S=s,E=b,W=t)
        if d=='N': return dict(bottom=n,top=s,N=t,S=b,E=e,W=w)
        if d=='S': return dict(bottom=s,top=n,N=b,S=t,E=e,W=w)
    res[fixed]=st['bottom']
    stack=[(pos[fixed],st)]
    D={'E':(0,1),'W':(0,-1),'N':(-1,0),'S':(1,0)}
    while stack:
        (r,c),s0=stack.pop()
        for d,(dr,dc) in D.items():
            q=(r+dr,c+dc)
            if q in cells and q not in seen:
                seen.add(q); s1=roll(s0,d); res[cells[q]]=s1['bottom']; stack.append((q,s1))
    return res
opp={'B':'T','T':'B','N':'S','S':'N','E':'W','W':'E'}
for it in L('math-g3-unit01-net-items.json'):
    r=fold(it['layout'],it.get('fixedPiece') or it['layout'][0]['piece'])
    ok=len(set(r.values()))==6 and len(r)==6
    if it['foldable']!=ok: bad(it['id'],'foldable',it['foldable'],ok)
    if ok and it['foldable']:
        # opposite pairs must match given faces
        gf=it['faces']; ginv={v:k for k,v in gf.items()}
        gopp={'top':'bottom','bottom':'top','front':'back','back':'front','left':'right','right':'left'}
        d2={v:k for k,v in r.items()}
        for lab,p in d2.items():
            q=d2[opp[lab]]
            if gf[q]!=gopp[gf[p]]: bad(it['id'],'opposite',p,q,gf[p],gf[q])
        # 形状与面的维度一致
        dim={'top':'长×宽','bottom':'长×宽','front':'长×高','back':'长×高','left':'宽×高','right':'宽×高'}
        sh={p['id']:p['shape'] for p in it['pieces']}
        for p,f in gf.items():
            if it['solid']=='cuboid' and sh[p]!=dim[f]: bad(it['id'],'shape-dim',p,sh[p],f)
        # 对面形状相同
        for p,f in gf.items():
            if sh[p]!=sh[ginv[gopp[f]]]: bad(it['id'],'opp-shape')
    print(it['id'].split('.')[-1],'foldable',it['foldable'],'sim',ok)
