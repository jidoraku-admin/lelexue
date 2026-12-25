"""化学第1-3单元题目自动核对：python3 -I chemistry_u1-3_check.py
检查：答案下标在选项内、选项重复、同文件重复题干、正确答案位置分布、选项数、
超纲关键词扫描、化学式下标写法不一致、方程式原子守恒（若出现“→”且含化学式）、docs/data 与产品资产一致性。"""
import json,re,collections,os
A='/home/user/lelexue/apps/chemistry/assets/rj/g9a/data/'
Dd='/home/user/lelexue/docs/data/'
def L(p): return json.load(open(p,encoding='utf-8'))
Q=[]  # (file,id,prompt,options,ans,expl)
for f in ['chemistry_unit1_questions','chemistry_unit2_questions','chemistry_unit2_e1_questions','chemistry_unit2_e3_questions','chemistry_unit2_e4_questions','chemistry_unit3_questions']:
    for s in L(A+f+'.json')['sets']:
        for x in s['questions']: Q.append((f,x['id'],x['prompt'],x['options'],x['answerIndex'],x['explanation']))
for x in L(A+'chemistry_lesson_questions.json')['questions']:
    if x['lesson'][:3] in('u01','u02','u03'): Q.append(('lesson_questions',x['id'],x['prompt'],x['options'],x['answerIndex'],x['explanation']))
print('选择题总数',len(Q))
bad=0
for f,i,p,o,a,e in Q:
    if not(0<=a<len(o)): print('答案越界',f,i); bad+=1
    if len(set(o))!=len(o): print('选项重复',f,i,o); bad+=1
    if len(o)<3: print('选项<3',f,i)
print('越界/重复选项问题数',bad)
c=collections.Counter(len(o) for *_,o,a,e in [(q[0],q[1],q[2],q[3],q[4],q[5]) for q in Q]); print('选项数分布',dict(c))
# 重复题干
d=collections.defaultdict(list)
for f,i,p,o,a,e in Q: d[re.sub(r'\W','',p)].append((f,i))
for k,v in d.items():
    if len(v)>1: print('同题干重复',v,k[:40])
# 位置分布
pos=collections.defaultdict(collections.Counter)
for f,i,p,o,a,e in Q: pos[f][a]+=1; pos['ALL'][a]+=1
for f,cn in pos.items(): print('答案位置',f,dict(sorted(cn.items())),'共',sum(cn.values()))
# 同一选项集合不同答案/相同题干不同答案
# 超纲关键词
kw=['向上排空气','排空气','验满','长颈漏斗','分液漏斗','氯酸钾','固液','碱性','相对分子质量','升华','置换反应','氧化铜','氯化铁','压强','碳酸','甲烷','0.03%','陶土网','石棉网']
for f,i,p,o,a,e in Q:
    t=p+' '.join(o)+e
    hit=[k for k in kw if k in t]
    if hit: print('关键词',hit,f,i)
# 化学式写法
for f,i,p,o,a,e in Q:
    t=p+' '.join(o)+e
    for m in re.findall(r'\b[A-Z][a-z]?\d+\b',t): print('ASCII下标',m,f,i)
# 游戏数据中的关键词与下标
gk=['向上排空气','验满','长颈漏斗','氯酸钾','固液','0.03%','甲烷','镁条','碳酸','氧化铜','三脚架']
for f in ['chemistry_pour_sort','chemistry_fragment_words','chemistry_triple_match','chemistry_more_sort','chemistry_unit2_sort','chemistry_unit2_build','chemistry_step_flow','chemistry_basket','chemistry_phenomena','chemistry_unit1_experiments','chemistry_unit2_experiments','chemistry_unit3_experiments','unit1_drop','unit1_drop_level2','unit1_match']:
    s=open(A+f+'.json',encoding='utf-8').read()
    for k in gk:
        n=s.count(k)
        if n: print('游戏',f,k,n)
# 倒水分类/碎片拼词 u1-3 关卡的 bottle 引用是否合法，答案是否可由碎片拼出
ps=L(A+'chemistry_pour_sort.json')['levels']; n=0
for lv in ps:
    if re.search(r'-u0[123]',lv['id']):
        ids={b['id'] for b in lv['bottles']}
        for it in lv['items']:
            n+=1
            if it['bottle'] not in ids: print('倒水 瓶不存在',lv['id'],it)
        used={it['bottle'] for it in lv['items']}
        if used!=ids: print('倒水 空瓶',lv['id'],ids-used)
print('倒水分类 u1-3 条目',n)
fw=L(A+'chemistry_fragment_words.json')['levels']; n=0
for lv in fw:
    if re.search(r'-u0[123]',lv['id']):
        for t in lv['targets']:
            n+=1
            if re.search(r'\d',''.join(t['answer'])): print('碎片答案含ASCII数字',lv['id'],t['answer'])
print('碎片拼词 u1-3 条目',n)
# 方程式原子守恒：u1-3 全部文本里是否存在含化学式的“→”方程式
EQ=0
txt=json.dumps([L(A+'chemistry_pour_sort.json'),L(A+'chemistry_fragment_words.json')],ensure_ascii=False)
EQ=len(re.findall(r'[A-Z][a-z]?[₀-₉0-9]*\s*(?:\+|→|=)\s*[A-Z]',txt))
print('含化学式的方程式条数(u1-3 范围内应为0；此处为全册两文件粗扫)',EQ)
# docs/data 与资产一致性
for sub,f in [('chemistry-u3-questions.json','chemistry_unit3_questions.json')]:
    a=L(Dd+sub); b=L(A+f)
    fa={x['id']:x for s in a['sets'] for x in s['questions']}; fb={x['id']:x for s in b['sets'] for x in s['questions']}
    print(sub,'题数',len(fa),len(fb),'id不同',set(fa)^set(fb))
    for k in fa:
        if k in fb and fa[k]!=fb[k]: print(' 内容不同',k)
for sub,f in [('chemistry-u3-drop.json',None),('chemistry-u3-match.json',None)]:
    a=L(Dd+sub); print(sub,{k:(v if not isinstance(v,list) else len(v)) for k,v in a.items() if k not in('source',)})
