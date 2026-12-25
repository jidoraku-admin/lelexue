"""英语 U4-6 题库结构检查：答案在选项内、选项重复、题干重复、答案位置分布、解析是否含答案文字。python3 -I 运行。"""
import json,collections,re
B='/home/user/lelexue/apps/english/assets/data/pep/question_bank/'
allq=[];n=0
stems=collections.defaultdict(list)
for u in (4,5,6):
  for t in ('choose','listen_choose','complete_dialogue','judge_passage','transform'):
    d=json.load(open(f'{B}unit{u}_{t}.json'))
    pos=collections.Counter()
    for q in d['questions']:
      n+=1
      qid=f"unit{u}_{t}:{q['id'].split('.')[-1]}"
      o=q.get('options')
      key=(q['stem'].get('text'),q['stem'].get('audio'))
      stems[key].append(qid)
      if o:
        txt=[x['text'] for x in o]
        i=q['answer']['index']
        if not 0<=i<len(o): print('ANSWER OUT OF RANGE',qid)
        if len(set(txt))!=len(txt): print('DUP OPTION',qid,txt)
        pos[i]+=1
        # 选项互相是否包含(可能多答案)
        ans=txt[i]
        if ans not in q['explanation']['text'] and not any(w in q['explanation']['text'] for w in re.split(r'[\s/、，。]',ans) if w): print('EXPL NO ANS',qid,ans,'|',q['explanation']['text'])
      else:
        acc=q['answer']['accepted']
        if not acc: print('NO ACC',qid)
    if pos: print(f'unit{u}_{t}: n={sum(pos.values())} 位置分布(0起)={dict(sorted(pos.items()))}')
for k,v in stems.items():
  if len(v)>1: print('DUP STEM',k,v)
print('总题数',n)
# 每单元合并位置分布
for u in (4,5,6):
  pos=collections.Counter(); m=0
  for t in ('choose','listen_choose','complete_dialogue','judge_passage'):
    for q in json.load(open(f'{B}unit{u}_{t}.json'))['questions']:
      pos[q['answer']['index']]+=1; m+=1
  print(f'unit{u} 选择题合并 n={m}',dict(sorted(pos.items())),'最大占比',round(max(pos.values())/m,2))
