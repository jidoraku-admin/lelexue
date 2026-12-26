import json,glob,sys,os
B='/home/user/lelexue/apps/english/assets/data/pep/question_bank/'
out=[]
for u in (4,5,6):
  for t in ('choose','listen_choose','complete_dialogue','judge_passage','transform'):
    d=json.load(open(f'{B}unit{u}_{t}.json'))
    for q in d['questions']:
      s=q['stem']
      line=f"[{q['id'].split('.')[-1]}] L{q.get('lesson')} stem={s.get('text')!r}"
      if s.get('audio'): line+=f" audio={s['audio']!r}"
      if 'options' in q:
        line+=" opts="+' | '.join(('*' if i==q['answer']['index'] else '')+o['text'] if True else '' for i,o in enumerate(q['options']))
      else: line+=" acc="+repr(q['answer'].get('accepted'))
      line+=" expl="+repr(q.get('explanation',{}).get('text'))
      for k in q:
        if k not in('id','itemType','knowledgePoints','level','difficulty','stem','options','answer','explanation','source','version','status','validation','lesson'): line+=f" {k}={q[k]!r}"
      out.append(line)
print('\n'.join(out))
