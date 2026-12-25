# 导出物理第4-6章全部题目为易读文本并做结构统计（python3 -I 运行）
import json,os,collections,sys
B='/home/user/lelexue/apps/physics/assets/pep/g8a/'
D=B+'data/'
L='ABCDEFGH'
out=[]
tot=collections.OrderedDict()
dist=collections.OrderedDict()
def add(file,tag,stem,opts,ans,expl='',extra=''):
    tot[file]=tot.get(file,0)+1
    if isinstance(ans,int) and opts:
        dist.setdefault(file,collections.Counter())[ans]+=1
    out.append(f"[{file}#{tag}] {stem}\n"+''.join(f"   {L[i]}. {o}\n" for i,o in enumerate(opts))+f"   答案: {L[ans] if isinstance(ans,int) and opts and ans<len(opts) else ans}"+(f"  解析: {expl}" if expl else '')+(f"  {extra}" if extra else '')+"\n")
for ch in (4,5,6):
    for kind in ('boss','review'):
        f=f'ch0{ch}-{kind}.json'
        for n,i in enumerate(json.load(open(D+f))['items']):
            role=(i.get('params') or {}).get('role','')
            add(f,i['id'].split('.')[-1],i['stem']['text'],[o['text'] for o in i['options']],i['answer']['index'],i['explanation']['text'],f"[{role or '正式'}/L{i['level']}]")
    # 一般关卡
for f in ['ch04-application','ch04-dispersion-concept','ch05-lens-concept','ch05-lens-application','ch06-balance-reading','ch06-density-application','ch06-density-calculation','ch06-mass-density']:
    d=json.load(open(D+f+'.json'))
    for n,q in enumerate(d['questions']):
        add(f+'.json',str(n+1),q['prompt'],q['options'],q['answer'],'',q.get('lesson',''))
    out.append(f"   <<{f} feedback>> {d.get('feedback')}\n")
for f,key in [('ch04-observation-reflection','questions'),('ch04-observation-mirror-image','questions')]:
    d=json.load(open(D+f+'.json'))
    for n,q in enumerate(d[key]): add(f+'.json',str(n+1),q['q'],q['options'],q['answer'])
d=json.load(open(D+'ch06-observation-density.json'))
for n,q in enumerate(d['predictions']): add('ch06-observation-density.json','pred%d'%(n+1),q['q'],q['options'],q['answer'])
# 学页小检查
for ch in (4,5,6):
    d=json.load(open(B+f'learn/ch0{ch}.json'))
    for les in d['lessons']:
        for s in les['screens']:
            if s['type']=='check':
                c=s['check']; add(f'learn/ch0{ch}.json',les['lessonId'],c['stem'],c['options'],c['answer'])
open('/tmp/pa/dump.txt','w').write(''.join(out))
for k,v in tot.items(): print(k,v,dict(sorted(dist.get(k,{}).items())))
print(sum(tot.values()))
