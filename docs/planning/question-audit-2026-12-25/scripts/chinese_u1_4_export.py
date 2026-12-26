# 导出语文 1-4 单元题目为易读文本（输出到 /tmp/au_chinese_u1_4/）
import os; os.makedirs('/tmp/au_chinese_u1_4', exist_ok=True)
import os
import json,os
A='/home/user/lelexue/apps/chinese/assets/tongbian/g3a/'
def J(f): return json.load(open(A+f,encoding='utf8'))
out={}
for u in range(1,5):
    L=[]
    d=J(f'chinese-unit{u}.json')
    L.append('## match')
    for p in d['stepA_match']['pairs']: L.append(f"{p['id']} L{p['lesson']} {p['char']} {p['pinyin']}")
    L.append('## cardplay')
    s=d['stepB_cardplay']; L.append('start '+json.dumps(s['start'],ensure_ascii=False))
    for h in s['hand']: L.append(f"{h.get('id')} L{h.get('lesson')} {h['char']} {h.get('pinyin')} rad={h.get('radical')}")
    L.append('## falling')
    c=d['stepC_falling']; L.append(c['question']+' T:'+''.join(t['char']+'('+t['radical']+')' for t in c['targets'])+' D:'+''.join(t['char']+'('+t['radical']+')' for t in c['distractors']))
    for g in c['lessonGroups']: L.append(f"L{g['lesson']} {g['question']} T:"+' '.join(f"{t['char']}({t['radical']})" for t in g['targets'])+' D:'+' '.join(f"{t['char']}({t['radical']})" for t in g['distractors']))
    for k in ('stepSentenceFill','stepTransfer'):
        L.append('## '+k+' '+d[k].get('note',''))
        for q in d[k]['questions']:
            L.append(f"{q['id']} L{q['lesson']} {q['sentence']} | {' / '.join(q['options'])} | ans={q['answerIndex']}:{q['options'][q['answerIndex']]}")
    L.append('## reading'); r=d['stepD_reading']; L.append(json.dumps(r['passage'],ensure_ascii=False))
    for q in r['questions']: L.append(f"{q['id']} {q['question']} | {' / '.join(q['options'])} | ans={q['answerIndex']}")
    w=J(f'chinese-unit{u}-wordchain-items.json')
    L.append('## wordchain')
    for it in w['items']: L.append(json.dumps(it,ensure_ascii=False))
    out[f'unit{u}']=L
    L=[]
    d=J(f'chinese-learn-unit{u}.json')
    for ls in d['lessons']:
        L.append(f"### L{ls['lesson']} {ls['title']} {ls['lessonId']} goal={ls.get('goal','')}")
        for sc in ls['screens']:
            x={k:v for k,v in sc.items()}
            L.append('SCREEN '+json.dumps(x,ensure_ascii=False))
        for k in ls.get('keyPoints',[]): L.append('KP '+k)
        L.append('WRITE '+json.dumps(ls.get('writeChars'),ensure_ascii=False))
        for ch,v in ls['charCards'].items():
            v={k:x for k,x in v.items() if k!='strokes'}
            L.append(f'CARD {ch} '+json.dumps(v,ensure_ascii=False))
    out[f'learn{u}']=L
for k,L in out.items(): open(f'/tmp/au_chinese_u1_4/{k}.txt','w').write('\n'.join(L))
# other
for f,key in (('chinese-g3a-after-class-items.json','lessons'),):
    d=J(f); L=[]
    for ls in d['lessons']:
        if ls['unit']>4: continue
        L.append(f"### L{ls['lesson']} U{ls['unit']} {ls['page']}")
        for c in ls['cards']: L.append('CARD '+c['point']+' :: '+c['method'])
        for it in ls['items']: L.append(f"{it['id']} {it['q']} | {' / '.join(it['options'])} | ans={it['answer']}")
    open('/tmp/au_chinese_u1_4/after.txt','w').write('\n'.join(L))
d=J('chinese-g3a-spot-items.json');L=[]
for un in d['units']:
    if un['unit']>4: continue
    for it in un['items']: L.append(json.dumps(it,ensure_ascii=False))
open('/tmp/au_chinese_u1_4/spot.txt','w').write('\n'.join(L))
d=J('chinese-g3a-textbook-point-items.json');L=[]
for g in d['groups']:
    if g['unit']>4: continue
    L.append(f"### {g['id']} U{g['unit']} {g['page']} {g['point']} {g.get('template')}")
    for it in g['items']: L.append(json.dumps(it,ensure_ascii=False))
open('/tmp/au_chinese_u1_4/tbpoint.txt','w').write('\n'.join(L))
L=[]
for u in range(1,5):
    d=J(f'chinese-garden-unit{u}.json')
    for g in d['groups']:
        L.append(f"### {g['id']} U{g['unit']} {g['page']} {g['point']}")
        for it in g['items']: L.append(json.dumps(it,ensure_ascii=False))
open('/tmp/au_chinese_u1_4/garden.txt','w').write('\n'.join(L))
