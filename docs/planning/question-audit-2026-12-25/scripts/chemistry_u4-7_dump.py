# 把第4-7单元题目导出成易读文本：python3 -I chemistry_u4-7_dump.py > /tmp/chem47.txt
import json,re,glob,os
D='/home/user/lelexue/apps/chemistry/assets/rj/g9a/data/'
def L(f): return json.load(open(D+f,encoding='utf-8'))
def unit_of(s):
    m=re.search(r'u(?:nit)?0?(\d)',s or '',re.I); return int(m.group(1)) if m else None
def mcq(q,tag=''):
    o=q.get('options',[]); a=q.get('answerIndex')
    print(f"[{q.get('id')}] L{q.get('level')} {q.get('knowledgePointId','')[-8:]} {tag}\n  Q: {q.get('prompt')}")
    for i,x in enumerate(o): print(f"   {'*' if i==a else ' '}{'ABCD'[i]}. {x}")
    print(f"  解析: {q.get('explanation')}")
for u in (4,5,6,7):
    d=L(f'chemistry_unit{u}_questions.json'); print(f'\n######## unit{u}_questions src={d.get("source")}')
    for s in d['sets']:
        print(f'== set {s["set"]}')
        for q in s['questions']: mcq(q)
print('\n######## lesson_questions u04-07')
for q in L('chemistry_lesson_questions.json')['questions']:
    if q['lesson'][:3] in ('u04','u05','u06','u07'): mcq(q,q['lesson'])
def raw(f,key,flt=lambda x:True):
    print(f'\n######## {f}')
    for x in L(f)[key]:
        if flt(x): print(json.dumps(x,ensure_ascii=False))
fu=lambda x: (unit_of(x.get('id'))in(4,5,6,7))
raw('chemistry_pour_sort.json','levels',fu)
raw('chemistry_fragment_words.json','levels',fu)
raw('chemistry_triple_match.json','levels',fu)
for f in ['chemistry_unit4_5_build.json','chemistry_unit4_build.json','chemistry_more_build.json']:
    raw(f,'builds',lambda x:x.get('unit') in (4,5,6,7)); print(json.dumps(L(f).get('criticalTips'),ensure_ascii=False))
raw('chemistry_more_sort.json','sorts',lambda x:x.get('unit') in (4,5,6,7))
raw('chemistry_particle_tasks.json','tasks')
print('\n######## step_flow'); 
for k,v in L('chemistry_step_flow.json')['specs'].items():
    if unit_of(k.split('.')[-2]) in (4,5,6,7): print(k,json.dumps(v,ensure_ascii=False))
print('\n######## phenomena')
for k,v in L('chemistry_phenomena.json')['scenes'].items():
    if unit_of(k) in (4,5,6,7): print(k,json.dumps(v,ensure_ascii=False))
print('\n######## unit_reviews')
for x in L('chemistry_unit_reviews.json')['units']:
    if x['unit']>=4: print(json.dumps(x,ensure_ascii=False))
for u in (4,5,6,7):
    print(f'\n######## unit{u}_experiments'); print(json.dumps(L(f'chemistry_unit{u}_experiments.json'),ensure_ascii=False,indent=1))
print('\n######## build_run'); 
for r in L('chemistry_build_run.json')['runs']: print(json.dumps(r,ensure_ascii=False))
print('\n######## units.json'); 
for x in L('chemistry_units.json')['units']:
    if x['unit']>=4: print(json.dumps(x,ensure_ascii=False))
print('\n######## learn checks')
for u in (4,5,6,7):
    d=json.load(open(f'/home/user/lelexue/apps/chemistry/assets/rj/g9a/learn/unit0{u}.json',encoding='utf-8'))
    for l in d['lessons']:
        for i,s in enumerate(l['screens']):
            if s['type']=='check':
                c=s['check']; print(f"[{l['lessonId'][-6:]}#{i}] {c['stem']} | "+' / '.join(('*' if j==c['answer'] else '')+o for j,o in enumerate(c['options'])))
