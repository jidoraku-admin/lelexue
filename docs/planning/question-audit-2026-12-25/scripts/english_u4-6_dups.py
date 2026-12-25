"""U4-6 重复题：同音频、同选项集+同答案、同题干（含跨题型）。python3 -I 运行。"""
import json,collections
B='/home/user/lelexue/apps/english/assets/data/pep/question_bank/'
aud=collections.defaultdict(list); opt=collections.defaultdict(list)
for u in (4,5,6):
  for t in ('choose','listen_choose','complete_dialogue','judge_passage','transform'):
    for q in json.load(open(f'{B}unit{u}_{t}.json'))['questions']:
      qid=f'u{u}_{t}:{q["id"][-5:]}'
      if q['stem'].get('audio'): aud[q['stem']['audio']].append(qid)
      if 'options' in q:
        key=(frozenset(o['text'] for o in q['options']),q['options'][q['answer']['index']]['text'])
        opt[key].append(qid)
      else: opt[('T',tuple(q['answer']['accepted']))].append(qid)
for k,v in aud.items():
  if len(v)>1: print('同音频',repr(k),v)
for k,v in opt.items():
  if len(v)>1: print('同选项集+答案/同答案文本',k[1] if k[0]!='T' else k,v)
