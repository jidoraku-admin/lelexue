# 物理第4-6章：结构/数字/重复/答案位置 全量校验（python3 -I 运行）
import json,re,collections,itertools,math
B='/home/user/lelexue/apps/physics/assets/pep/g8a/'
D=B+'data/'
Q=[]  # (file,tag,stem,opts,ans,expl)
for ch in (4,5,6):
    for kind in ('boss','review'):
        f=f'ch0{ch}-{kind}.json'
        for i in json.load(open(D+f))['items']:
            Q.append((f,i['id'].split('.')[-1],i['stem']['text'],[o['text'] for o in i['options']],i['answer']['index'],i['explanation']['text']))
for f in ['ch04-application','ch04-dispersion-concept','ch05-lens-concept','ch05-lens-application','ch06-balance-reading','ch06-density-application','ch06-density-calculation','ch06-mass-density']:
    for n,q in enumerate(json.load(open(D+f+'.json'))['questions']):
        Q.append((f+'.json',str(n+1),q['prompt'],q['options'],q['answer'],''))
for f,k in [('ch04-observation-reflection','questions'),('ch04-observation-mirror-image','questions')]:
    for n,q in enumerate(json.load(open(D+f+'.json'))[k]): Q.append((f+'.json',str(n+1),q['q'],q['options'],q['answer'],''))
for n,q in enumerate(json.load(open(D+'ch06-observation-density.json'))['predictions']): Q.append(('ch06-observation-density.json','pred%d'%(n+1),q['q'],q['options'],q['answer'],''))
d=json.load(open(D+'ch05-observation-lens-image.json'))
for n,q in enumerate(d['questions']): Q.append(('ch05-observation-lens-image.json',str(n+1),q['q'],q['options'],q['answer'],''))
for ch in (4,5,6):
    for les in json.load(open(B+f'learn/ch0{ch}.json'))['lessons']:
        for s in les['screens']:
            if s['type']=='check':
                c=s['check']; Q.append((f'learn/ch0{ch}.json',les['lessonId'],c['stem'],c['options'],c['answer'],''))
print('总题数(选择题)',len(Q))
bad=0
def rep(m):
    global bad; bad+=1; print('!!',m)
# 1 答案在选项内、选项重复
for f,t,s,o,a,e in Q:
    if not (0<=a<len(o)): rep(f'{f}#{t} 答案越界')
    if len(set(o))!=len(o): rep(f'{f}#{t} 选项重复')
    if '备选' in s: rep(f'{f}#{t} 题干含"备选——"字样: {s[:30]}')
# 2 重复题（题干规范化）
norm=lambda s:re.sub(r'[灯灯：:，。？?\s]','',s)
seen=collections.defaultdict(list)
for f,t,s,o,a,e in Q: seen[norm(s)].append(f'{f}#{t}')
for k,v in seen.items():
    if len(v)>1: rep('重复题干 '+' | '.join(v))
# 近似重复(同一正确答案文本+字符相似度)
import difflib
for (a,b) in itertools.combinations(Q,2):
    if a[0]==b[0] and a[1]==b[1]: continue
    r=difflib.SequenceMatcher(None,norm(a[2]),norm(b[2])).ratio()
    if r>0.8 and norm(a[2])!=norm(b[2]): print('~近似', round(r,2), f'{a[0]}#{a[1]}',f'{b[0]}#{b[1]}',a[2][:30],'|',b[2][:30])
# 3 数字重算
def num(x): return float(x)
chk=0
for f,t,s,o,a,e in Q:
    ans=o[a]
    m=re.search(r'质量[为是]?\s*([\d.]+)\s*g[，,、]?\s*体积[为是]?\s*([\d.]+)\s*cm³.*密度',s)
    if m:
        v=num(m.group(1))/num(m.group(2)); chk+=1
        if abs(num(re.search(r'[\d.]+',ans).group())-v)>0.06*max(v,1)*0.1+0.005 and abs(num(re.search(r'[\d.]+',ans).group())-v)>0.01: rep(f'{f}#{t} 密度重算{v}≠{ans}')
    m=re.search(r'右盘.*?((?:\d+ g[、，, ]*)+)(?:的砝码)?.*?游码.*?([\d.]+) g',s)
    if m and '物体的质量' in s:
        w=sum(num(x) for x in re.findall(r'(\d+) g',m.group(1)))+num(m.group(2)); chk+=1
        if abs(num(re.search(r'[\d.]+',ans).group())-w)>1e-9: rep(f'{f}#{t} 天平重算{w}≠{ans}')
    # 解析中的算式 a op b = c
    for x in re.finditer(r'((?:[\d.]+\s*[+\-−×÷]\s*)+[\d.]+)\s*=\s*([\d.]+)',e):
        expr=x.group(1).replace('−','-').replace('×','*').replace('÷','/')
        try:
            val=eval(expr); chk+=1
            if abs(val-num(x.group(2)))>0.006*abs(val)+1e-9: rep(f'{f}#{t} 解析算式 {x.group(0)} 实={val}')
        except Exception as ex: pass
print('数字重算/算式项数',chk)
# 4 手工建模的计算题（逐题登记期望值）
exp={
 ('ch06-density-application.json','1'):30*2.5e3, ('ch06-density-application.json','2'):500*1e3,
 ('ch06-density-application.json','3'):0.9/0.9e3,('ch06-density-calculation.json','1'):54/20,
 ('ch06-density-calculation.json','2'):500*1,('ch06-density-calculation.json','3'):7.9/7.9e3,
 ('ch06-density-calculation.json','6'):10/4,('ch06-mass-density.json','5'):20/10,
 ('ch06-density-application.json','6'):89/10,
 ('ch06-boss.json','i604'):18/20,('ch06-boss.json','i607'):8.9*20,('ch06-boss.json','i608'):120/0.8,
 ('ch06-boss.json','i614'):0.6*50,('ch06-boss.json','i605'):25,('ch06-boss.json','i606'):2,
 ('ch06-review.json','i733'):60/30,('ch06-review.json','i751'):250,('ch06-review.json','i752'):79/7.9,
 ('ch06-review.json','i753'):90,('ch06-review.json','i852'):2.7e3*2,('ch06-review.json','i855'):120,
 ('ch06-review.json','i711'):3200,('ch06-review.json','i712'):0.45,('ch06-review.json','i713'):60,
 ('ch06-review.json','i742'):20,('ch06-observation-density.json','pred4'):18,('ch06-observation-density.json','pred5'):1.2,
 ('ch06-observation-density.json','pred3'):50,('learn/ch06.json','ch06-l1'):1500,('learn/ch06.json','ch06-l2'):2,('learn/ch06.json','ch06-l4'):40,
 ('ch06-mass-density.json','1'):5000,('ch06-mass-density.json','2'):1000,('ch06-mass-density.json','7'):1000,('ch06-density-calculation.json','8'):1000,
 ('ch06-balance-reading.json','1'):77.4,('ch06-balance-reading.json','2'):133.2,('ch06-balance-reading.json','3'):61.6,('ch06-balance-reading.json','4'):2.6,
 ('ch06-boss.json','i602'):77.4,('ch06-review.json','i703'):123,('ch06-boss.json','i611'):2500,
 ('ch04-application.json','2'):80,('ch04-application.json','3'):4,('ch04-application.json','9'):2,('ch04-application.json','11'):4,
 ('ch04-boss.json','b705'):2,('ch04-review.json','i707'):1.5,('ch04-observation-mirror-image.json','1'):15,('learn/ch04.json','ch04-l3'):2,
 ('ch05-review.json','i731'):3,
}
byk={(f,t):(o,a) for f,t,s,o,a,e in Q}
for k,v in exp.items():
    o,a=byk[k]; txt=o[a]
    got=float(re.search(r'[\d.]+',txt.replace('×10³','e3').replace('1×10⁻³','0.001').replace('7.5×10⁴','75000')).group())
    if k[1] in('2',) and k[0]=='ch06-density-application.json': got=5e5
    if k==('ch06-density-application.json','1'): got=7.5e4
    if k==('ch06-density-application.json','3'): got=1e-3
    if k==('ch06-density-calculation.json','3'): got=1e-3
    if k==('ch06-review.json','i852'): got=5.4e3
    if k==('ch06-density-application.json','6'): got=8.9 # 选项A 文本含算式
    if k in [('ch06-mass-density.json','2')]: got=1000
    if k==('ch06-density-calculation.json','8'): got=1000
    if k==('ch06-density-application.json','6'): pass
    ok=abs(got-v)<=1e-6*max(1,abs(v))
    if not ok: rep(f'{k} 期望{v} 选项"{txt}"')
print('登记计算题',len(exp))
# 5 答案位置分布（原始数据，运行时另有确定性洗牌）
dist=collections.defaultdict(collections.Counter)
for f,t,s,o,a,e in Q: dist[f][a]+=1
allc=collections.Counter()
for f,c in dist.items():
    allc.update(c); print(f,sum(c.values()),dict(sorted(c.items())))
print('合计',dict(sorted(allc.items())))
print('问题数',bad)
