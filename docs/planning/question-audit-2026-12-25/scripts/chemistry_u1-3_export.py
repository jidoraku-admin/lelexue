import json,sys,os
D='/home/user/lelexue/apps/chemistry/assets/rj/g9a/data/'
def L(f): return json.load(open(D+f,encoding='utf-8'))
out=[]
def q(x,tag=''):
    o=x.get('options',[])
    s=f"[{x.get('id')}] {tag}kp={x.get('knowledgePointId','')} L{x.get('level')} {x.get('lesson','')}\n  Q: {x['prompt']}\n"
    for i,t in enumerate(o): s+=f"   {'*' if i==x.get('answerIndex') else ' '}{i}. {t}\n"
    s+=f"  解析: {x.get('explanation')}"
    for k in x:
        if k not in('id','knowledgePointId','level','lesson','prompt','options','answerIndex','explanation'): s+=f"\n  {k}: {x[k]}"
    return s
for f in ['chemistry_unit1_questions','chemistry_unit2_questions','chemistry_unit2_e1_questions','chemistry_unit2_e3_questions','chemistry_unit2_e4_questions','chemistry_unit3_questions']:
    d=L(f+'.json'); print('=====',f, {k:v for k,v in d.items() if k not in('sets',)})
    for s in d['sets']:
        print('--- set',s['set'])
        for x in s['questions']: print(q(x))
d=L('chemistry_lesson_questions.json'); print('===== lesson_questions')
for x in d['questions']:
    if x['lesson'][:3] in('u01','u02','u03'): print(q(x))
