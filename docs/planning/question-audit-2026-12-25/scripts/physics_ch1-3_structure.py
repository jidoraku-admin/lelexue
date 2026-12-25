# 物理第1-3章结构校验：答案在选项内、选项重复、同题重复、叠字笔误、答案位置分布。
# 运行：python3 -I physics_ch1-3_structure.py
import json,glob,os,re,collections
B='/home/user/lelexue/apps/physics/assets/pep/g8a/data/'
L='/home/user/lelexue/apps/physics/assets/pep/g8a/learn/'
Q=[]  # (file,id,stem,options,ans_idx,exp)
def add(f,i,stem,opts,ans,exp=''):
    Q.append((f,i,stem,opts,ans,exp))
for f in sorted(glob.glob(B+'ch0[123]*.json')):
    d=json.load(open(f)); b=os.path.basename(f)
    if 'items' in d:
        for n,it in enumerate(d['items']):
            a=it['answer']
            if a['kind']=='choice': add(b,it['id'].split('.')[-1],it['stem']['text'],[o['text'] for o in it['options']],a['index'],it['explanation']['text'])
            else: add(b,it['id'].split('.')[-1],it['stem']['text'],[],None,it['explanation']['text'])
    for n,q in enumerate(d.get('questions',[]) if isinstance(d.get('questions'),list) else []):
        opts=q.get('options',[]); a=q.get('answer',q.get('correctIndex'))
        add(b,str(n),q.get('prompt') or q.get('stem'),opts,a,q.get('explain',''))
    if 'choice' in d and 'options' in d['choice']:
        c=d['choice']; add(b,'choice',c['prompt'],c['options'],c['answer'])
    if 'summary' in d and 'options' in d['summary']:
        s=d['summary']; add(b,'summary',s['q'],s['options'],s['answer'],s.get('why',''))
for c in (1,2,3):
    d=json.load(open(L+'ch0%d.json'%c))
    for les in d['lessons']:
        for s in les['screens']:
            if 'check' in s:
                k=s['check']; add('learn/ch0%d.json'%c,les['lessonId'],k['stem'],k['options'],k['answer'])
print('总题数(选择/数值/其他合计)',len(Q))
bad=0
for f,i,stem,opts,ans,exp in Q:
    if opts:
        if not isinstance(ans,int) or not (0<=ans<len(opts)): print('答案越界',f,i); bad+=1
        if len(set(opts))!=len(opts): print('选项重复',f,i,opts); bad+=1
    for t in (stem,exp,*opts):
        m=re.search(r'(.{1,3})\1',t) if False else None
    for t in [stem,exp]+opts:
        m=re.search(r'(属于|因为|所以|可以|需要|使用)\1',t)
        if m: print('叠字笔误',f,i,m.group(0),'|',t[:50]); bad+=1
print('结构问题数',bad)
# 同题重复（题干规范化后相同，或同题干不同文件）
norm=lambda s:re.sub(r'[\s，。？！：:、（）()「」“”"灯灯]','',s)
seen=collections.defaultdict(list)
for f,i,stem,opts,ans,exp in Q: seen[norm(stem)].append((f,i))
print('--- 题干完全相同（规范化后）')
for k,v in seen.items():
    if len(v)>1: print(v,k[:40])
# 近似重复（字符bigram Jaccard>=0.8）
def bg(s): s=norm(s); return {s[i:i+2] for i in range(len(s)-1)}
print('--- 题干高度相似(Jaccard>=0.75)')
for a in range(len(Q)):
    for b in range(a+1,len(Q)):
        if norm(Q[a][2])==norm(Q[b][2]): continue
        A,Bs=bg(Q[a][2]),bg(Q[b][2])
        if A and Bs and len(A&Bs)/len(A|Bs)>=0.75: print(Q[a][:2],Q[b][:2],Q[a][2][:30],'|',Q[b][2][:30])
print('--- 答案位置分布（数据文件原始顺序；运行时按题 id 洗牌 PH-IN-62，见报告）')
byf=collections.defaultdict(collections.Counter)
for f,i,stem,opts,ans,exp in Q:
    if opts: byf[f][ans]+=1
tot=collections.Counter()
for f,c in byf.items():
    print(f,dict(sorted(c.items())),'n=',sum(c.values())); tot.update(c)
print('合计',dict(sorted(tot.items())),sum(tot.values()))
