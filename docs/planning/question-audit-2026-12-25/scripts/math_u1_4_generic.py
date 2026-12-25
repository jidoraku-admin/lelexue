# 通用：答案位置分布、答案在选项内、重复题、选项重复、解析中答案出现与否
import json,glob,os,collections,re
D='/home/user/lelexue/apps/math/assets/pep/g3a/data/'
tot=0
for f in sorted(glob.glob(D+'*unit0[1-4]*')):
    d=json.load(open(f)); n=os.path.basename(f)
    its=d['items']; tot+=len(its)
    pos=collections.Counter(); stems=collections.defaultdict(list)
    for it in its:
        if 'stem' not in it: continue
        s=it['stem']['text']; stems[s].append(it['id'])
        a=it['answer']; o=it.get('options')
        if o is None:
            print(n,it['id'],'NO OPTIONS',a); continue
        if a.get('kind')!='choice': print(n,it['id'],'kind',a)
        idx=a.get('index')
        if not (isinstance(idx,int) and 0<=idx<len(o)): print(n,it['id'],'ANSWER OUT OF RANGE',a)
        pos[idx]+=1
        ts=[x['text'] for x in o]
        if len(set(ts))!=len(ts): print(n,it['id'],'DUP OPTIONS',ts)
        if len(o)!=3: print(n,it['id'],'n options',len(o))
    print(n,len(its),'answer-pos',dict(pos))
    for s,ids in stems.items():
        if len(ids)>1: print('  DUP STEM',ids,s)
print('total',tot)
