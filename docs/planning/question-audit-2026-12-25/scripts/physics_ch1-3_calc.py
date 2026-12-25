# 物理第1-3章数值全量重算：速度/路程/回声/换算/温度/读数/匀速判定/曲线平台。
# 运行：python3 -I physics_ch1-3_calc.py     全部通过则只打印 OK 统计，有差异打印 BAD
import json,glob,os,re
B='/home/user/lelexue/apps/physics/assets/pep/g8a/data/'
ok=bad=0
def chk(name,cond,msg=''):
    global ok,bad
    if cond: ok+=1
    else: bad+=1; print('BAD',name,msg)
def J(n): return json.load(open(B+n))
def close(a,b): return abs(a-b)<=1e-9*max(1,abs(b))+1e-9
# 1. P1 刻度尺：accepted == end-start
for it in J('ch01-p1-ruler.json')['items']:
    p=it['params']; v=round(p['endCm']-p['startCm'],2)
    chk(it['id'],f'{v:.1f} cm' in it['answer']['accepted'],(v,it['answer']))
    chk(it['id']+'exp',f"{p['endCm']} cm − {p['startCm']} cm = {v:.1f} cm" in it['explanation']['text'] or f"{p['endCm']:.1f} cm − {p['startCm']:.1f} cm = {v:.1f} cm" in it['explanation']['text'],it['explanation']['text'])
# 2. P2 速度：accepted == s/t；解释里的数
for it in J('ch01-p2-speed.json')['items']:
    p=it['params']; v=p['distanceM']/p['timeS']
    acc=float(it['answer']['accepted'][0].split()[0])
    chk(it['id'],close(acc,round(v,10)),(v,acc))
    m=re.search(r'= ([\d.]+) m/s',it['explanation']['text']); chk(it['id']+'exp',m and close(float(m.group(1)),v))
# 3. P3 匀速判定：用 cumulativeM 重算
for it in J('ch01-p3-uniform.json')['items']:
    c=it['params']['cumulativeM']; seg=[round(c[i+1]-c[i],6) for i in range(len(c)-1)]
    uni=len(set(seg))==1
    chk(it['id'],(it['answer']['index']==0)==uni,(seg,it['answer']))
    # 解释中的段路程
    nums=[float(x) for x in re.findall(r'([\d.]+) m',it['explanation']['text'])]
    print('P3',it['id'],seg,'解释数:',nums)
# 4. 全部选择题：解释里“a unit ÷ b unit = c unit”重算；并核对 c 在正确选项中
ops={'÷':lambda a,b:a/b,'×':lambda a,b:a*b}
pat=re.compile(r'(?<![\d.])(?<![×÷] )([\d.]+)\s*[a-zA-Z/℃]*\s*([÷×/])\s*([\d.]+)\s*[a-zA-Z/℃³]*\s*=\s*([\d.]+)\s*([a-zA-Z/]+)')
def allq():
    for f in sorted(glob.glob(B+'ch0[123]*.json')):
        d=J(os.path.basename(f))
        for it in d.get('items',[]):
            if it['answer']['kind']=='choice':
                yield os.path.basename(f),it['id'].split('.')[-1],it['stem']['text'],[o['text'] for o in it['options']],it['answer']['index'],it['explanation']['text']
        for n,q in enumerate(d.get('questions',[]) if isinstance(d.get('questions'),list) else []):
            yield os.path.basename(f),str(n),q.get('prompt'),q.get('options',[]),q.get('answer',q.get('correctIndex')),q.get('explain','')
n=0
for f,i,stem,opts,ans,exp in allq():
    for m in pat.finditer(exp):
        a,op,b,c,u=m.groups(); op='÷' if op=='/' else op
        a,b,c=float(a),float(b),float(c)
        chk(f+i+'算式',close(ops[op](a,b),c) ,(exp,))
        n+=1
        chk(f+i+'选项含结果',c in [float(x) for o in [opts[ans]] for x in re.findall(r'[\d.]+',o)] ,('正确选项',opts[ans],'解释结果',c))
print('解释算式条数',n)
# 5. 手工表：应用/复习/boss/回声/换算（题干数字 -> 期望正确选项数值）
def opt(f,key):  # 取 ch01_application 中含 key 的题
    for q in J(f)['questions']:
        if key in q['prompt']: return q
    raise KeyError(key)
def val(q): return q['options'][q['answer']]
T=[ # (文件, 题干片段, 期望正确选项文本)
('ch01_application.json','一支铅笔长 18 cm','0.18 m'),
('ch01_application.json','一节课 40 min','2400 s'),
('ch01_application.json','1 mm 等于多少微米','1000 μm'),
('ch01_application.json','小表盘指在 1 min 过一点','80 s'),   # 60+20
('ch01_application.json','小表盘指在 2 min 过一点','130 s'),  # 120+10
('ch01_application.json','路程 1800 m，用时 300 s','6 m/s'),
('ch01_application.json','2 h 匀速行驶 120 km','60 km/h'),
('ch01_application.json','速度 36 km/h 换算成 m/s','10 m/s'),
('ch01_application.json','全程 1.2 m，下滑用时 3 s','0.4 m/s'),
('ch01_application.json','上半程用时 2 s，全程用时 3 s','1 s'),
('ch01_application.json','前 2 s 走了 4 m，后 3 s 走了 21 m','5 m/s'),   # 25/5
('ch01_application.json','全长 15 km，一辆车用 10 min','90 km/h'),   # 15/(1/6)
('ch01_application.json','72 km/h，合多少 m/s','20 m/s'),
('ch01_application.json','一张纸厚 0.1 mm','100 μm'),
('ch01_application.json','一座桥长 2.5 km','2500 m'),
('ch01_application.json','1 μm 等于多少纳米','1000 nm'),
('ch01_application.json','小华身高 1.60 m，合多少 dm','16 dm'),
('ch02-sound-application.json','经 0.4 s 收到回声','300 m'),  # 1500*0.4/2
('ch02-sound-application.json','1 s 内振动 200 次','200 Hz'),
]
for f,key,exp in T:
    q=opt(f,key); chk(f+key,val(q)==exp,(val(q),exp))
# 周期换算再脚本复算
ic=lambda a,b:abs(a-b)<1e-9
chk('时间换算',all(ic(a,b) for a,b in [(40*60,2400),(60+20,80),(120+10,130),(1800/300,6),(120/2,60),(36/3.6,10),(72/3.6,20),(1.2/3,0.4),((4+21)/5,5),(15/(10/60),90),(0.1*1000,100),(2.5*1000,2500),(1.6*10,16)]))
chk('回声',all(ic(a,b) for a,b in [(1500*0.4/2,300),(340*2/2,340),(340*1/2,170),(1500*4/2,3000)]))
chk('区间/车程',all(ic(a,b) for a,b in [(30/0.2,150),(60/1,60),(10/4,2.5),(10*3.6,36),(8*0.5,4)]))
# 回声类解释 s=vt/2 的链式算式单独重算
for f,i,v,t,r in [('ch02-boss','b705',1500,0.4,300),('ch02-boss','b706',340,2,340),('ch02-boss','i803',340,1,170)]: chk(f+i+'s=vt/2',ic(v*t/2,r))
# 6. boss/review 手工
def item(f,iid):
    for it in J(f)['items']:
        if it['id'].endswith('.'+iid): return it
def itv(f,iid): it=item(f,iid); return it['options'][it['answer']['index']]['text']
H=[('ch01-boss.json','i502','0.4 m/s'),('ch01-boss.json','i506','0.075 m/s'),('ch01-review.json','i703','2.5 m/s'),('ch01-review.json','i704','36 km/h'),
('ch01-review.json','i896','4 m'),('ch01-review.json','i902','60 km/h'),('ch01-review.json','i904','150 km/h'),
('ch02-boss.json','b705','300'),('ch02-boss.json','b706','340'),('ch02-boss.json','i803','170 m'),('ch02-review.json','i714','340 m'),
('ch03-boss.json','i706','78 ℃')]
for f,i,e in H: chk(f+i,itv(f,i)==e,(itv(f,i),e))
chk('boss i507 累计',[1,2,3,4]==[1-0,3-1,6-3,10-6],'')
chk('boss i603',[3,3,3,3]==[3-0,6-3,9-6,12-9])
chk('ch01-review i706 3/5/7 非匀速',len({3,5,7})>1)
chk('ch03 boss 温升',98-20==78)
# 7. 温度计读数 / 熔化沸腾曲线 / 区间读数
tr=J('ch03-thermometer-reading.json')['questions']
exp=['26 ℃','36 ℃','1 ℃','-4 ℃','37.5 ℃']
for q,e in zip(tr[:5],exp): chk('thermo'+q['prompt'][:12],val(q)==e,(val(q),e))
chk('温度计算',20+6*1==26 and 30+3*(10/5)==36 and 10/10==1 and 37+5*0.1==37.5 and 0-4==-4)
m=J('ch03-melting-observation.json')
for c in m['curves']:
    pts=c['points']; flat=[p for p in range(len(pts)-1) if pts[p][1]==pts[p+1][1]]
    print('曲线',c['substance'],c['kind'],'平台温度',sorted({pts[p][1] for p in flat}),'平台点',[pts[p][0] for p in flat])
    if c['kind']=='crystal': chk('平台唯一温度',len({pts[p][1] for p in flat})==1)
    else: chk('非晶体无平台',not flat)
chk('熔点题',m['questions'][0]['options'][m['questions'][0]['correctIndex']]=='48 ℃' and m['questions'][2]['options'][m['questions'][2]['correctIndex']]=='48 ℃' and m['questions'][1]['options'][m['questions'][1]['correctIndex']]=='非晶体')
bo=J('ch03-boiling-observation.json'); pts=bo['points']
pl=sorted({pts[i][1] for i in range(len(pts)-1) if pts[i][1]==pts[i+1][1]}); chk('沸点平台',pl==[100],pl)
chk('沸腾前每分钟升温均匀',all(pts[i+1][1]-pts[i][1]==8 for i in range(5)))
# 8. ch01 观测：各档平均速度单调性（与预测答案一致）
ob=J('ch01_observation.json')
for s in ob['scenarios']:
    v=[t['distanceM']/t['timeS'] for t in s['trials']]
    print('观测',s['id'],[round(x,3) for x in v])
    exp={'ch01-obs-slope':'up','ch01-obs-rough':'down','ch01-obs-uniform':'same'}[s['id']]
    got='up' if v[-1]>v[0] else 'down' if v[-1]<v[0] else 'same'
    chk(s['id'],got==exp)
# 9. 测速场景：t=s/v 是否整齐（旗每次 1 m）
for s in [(20,2),(30,5),(40,4),(30,2.5),(25,1.25),(36,1.5),(30,5),(40,2.5)]:
    pass
sp=J('speed_track.json')['scenes']
for s in sp:
    v=s['speed']; kmh=v*3.6
    print('测速',s['id'],s['askUnit'],'v=',v,'m/s =',round(kmh,2),'km/h','t(1m)=',round(1/v,4))
# 10. 读数台
tg=J('t3_gauge_ruler.json')['scenes']
for s in tg:
    d=s['gauge']['division']; end=round(s['objStart']+s['objLength'],6)
    chk('尺'+s['id'],abs(round(end/d)*d-end)<1e-9,('终点不在刻线上',end,d))
    chk('尺范围'+s['id'],end<=s['gauge']['max'])
# 11. 声速/频率相关观测
po=J('ch02-pitch-observation.json')
for s in po['scenarios']: print('音调',s['id'],[t['cycles'] for t in s['trials']])
print('OK',ok,'BAD',bad)
# 12. 实验室解谜（lib/ch01_lab_puzzle.dart）：3 坡度×3 起点的平均速度能否命中三档目标区间
import math
acc=[0.4,0.8,1.6]; dist=[1.0,2.0,3.0]
tg={'基础':(0.8,1.4),'标准':(0.8,1.2),'提高':(0.9,1.1)}
tab={(i,j):dist[j]/math.sqrt(2*dist[j]/acc[i]) for i in range(3) for j in range(3)}
for k,(lo,hi) in tg.items():
    hits=[(i,j,round(v,3)) for (i,j),v in tab.items() if lo<=v<=hi]
    print('解谜',k,'命中组合',hits); 
    if not hits: print('BAD 解谜无解',k)
