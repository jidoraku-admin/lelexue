# 移植 packages/shared/lib/question/choice_shuffle.dart 与 apps/physics/lib/data/option_shuffle.dart，
# 算出第1-3章选择题在 App 里实际显示时的正确答案位置分布。运行：python3 -I physics_ch1-3_runtime_position.py
import json,glob,os,collections
M=0xffffffff
def mul32(a,b):
    ah=(a>>16)&0xffff; al=a&0xffff; bh=(b>>16)&0xffff; bl=b&0xffff
    high=(ah*bl+al*bh)&0xffff
    return ((high<<16)+al*bl)&M
def fnv(s):
    h=0x811c9dc5
    for i in range(0,len(s.encode('utf-16-le')),2):
        c=int.from_bytes(s.encode('utf-16-le')[i:i+2],'little'); h^=c; h=mul32(h,0x01000193)
    return h
def shuffle(qid,opts,ans,slot=None):
    n=len(opts)
    if ans<0 or ans>=n or n<2 or n>6: return ans
    state=(fnv(qid)^mul32(0,0x9e3779b1))&M
    def nxt():
        nonlocal state
        state=(state+0x9e3779b9)&M; z=state
        z=mul32(z^(z>>16),0x85ebca6b); z=mul32(z^(z>>13),0xc2b2ae35); return (z^(z>>16))&M
    sh=list(range(n))
    for i in range(n-1,0,-1):
        j=nxt()%(i+1); sh[i],sh[j]=sh[j],sh[i]
    idx=sh; pos=idx.index(ans)
    if slot is not None and n>=3:
        t=slot%n; idx[t],idx[pos]=idx[pos],idx[t]; pos=t
    return pos
B='/home/user/lelexue/apps/physics/assets/pep/g8a/'
res=collections.defaultdict(collections.Counter)
for f in sorted(glob.glob(B+'data/ch0[123]*.json')):
    d=json.load(open(f)); b=os.path.basename(f)
    for it in d.get('items',[]) if isinstance(d,dict) else []:
        a=it['answer']
        if a['kind']=='choice': res[b][shuffle(it['id'],[o['text'] for o in it['options']],a['index'])]+=1
    if isinstance(d,dict) and isinstance(d.get('questions'),list) and 'id' in d and d.get('type')=='choice':
        # choice_level.dart：种子 id|prompt，slot=题序号（0 起）
        for i,q in enumerate(d['questions']): res[b][shuffle(d['id']+'|'+q['prompt'],q['options'],q['answer'],slot=i)]+=1
for c in (1,2,3):
    d=json.load(open(B+'learn/ch0%d.json'%c)); k=0
    for l in d['lessons']:
        for s in l['screens']:
            if 'check' in s:
                ck=s['check']; res['learn/ch0%d'%c][shuffle(ck['stem'],ck['options'],ck['answer'],slot=k)]+=1; k+=1
tot=collections.Counter()
for f,c in res.items():
    n=sum(c.values()); tot.update(c)
    print(f"{f:34s} n={n:3d}",dict(sorted(c.items())),'最大占比 %.0f%%'%(100*max(c.values())/n))
n=sum(tot.values()); print('合计',n,dict(sorted(tot.items())),{k:'%.0f%%'%(100*v/n) for k,v in sorted(tot.items())})
