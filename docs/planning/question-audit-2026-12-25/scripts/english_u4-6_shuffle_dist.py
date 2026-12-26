"""按 packages/shared 的 shuffleChoiceOptions 算法（FNV1a + splitmix32）移植，计算 U4-6 题库实际显示时的正确答案位置分布。python3 -I 运行。"""
import json,collections,re
M=0xffffffff
def mul32(a,b): return (a*b)&M
def fnv(s):
    h=0x811c9dc5
    for ch in s.encode('utf-16-le')[::2] if False else [ord(c) for c in s]:  # codeUnits（本库 id 全为 ASCII）
        h^=ch; h=mul32(h,0x01000193)
    return h
def shuffle(qid,n,ans,salt=0):
    mov=list(range(n)); sh=list(mov)
    st=(fnv(qid)^mul32(salt&M,0x9e3779b1))&M
    def nxt():
        nonlocal st
        st=(st+0x9e3779b9)&M; z=st
        z=mul32(z^(z>>16),0x85ebca6b); z=mul32(z^(z>>13),0xc2b2ae35)
        return (z^(z>>16))&M
    for i in range(len(sh)-1,0,-1):
        j=nxt()%(i+1); sh[i],sh[j]=sh[j],sh[i]
    return sh.index(ans)  # order[新]=原 → 新下标
B='/home/user/lelexue/apps/english/assets/data/pep/question_bank/'
tot=collections.Counter(); 
for u in (4,5,6):
  allp=collections.Counter(); m=0
  for t in ('choose','listen_choose','complete_dialogue','judge_passage'):
    d=json.load(open(f'{B}unit{u}_{t}.json')); salt=d.get('shuffleSalt',0)
    pos=collections.Counter()
    for q in d['questions']:
      n=len(q['options']); p=shuffle(q['id'],n,q['answer']['index'],salt)
      pos[p]+=1; allp[p]+=1; m+=1
      if t=='complete_dialogue' and q['stem']['text'].count('____')!=1: print('BLANK COUNT',q['id'])
    print(f'unit{u}_{t} salt={salt} n={sum(pos.values())} 实际位置分布={dict(sorted(pos.items()))} 最大占比={max(pos.values())/sum(pos.values()):.2f}')
  print(f'unit{u} 合计 n={m} {dict(sorted(allp.items()))} 最大占比={max(allp.values())/m:.2f}')
# 验收卷（acceptance_bank）不带 salt 洗 choose 题
for u in (4,5,6):
  d=json.load(open(f'{B}unit{u}_choose.json')); pos=collections.Counter()
  for q in d['questions']: pos[shuffle(q['id'],len(q['options']),q['answer']['index'],0)]+=1
  print(f'unit{u}_choose（验收卷 acceptance_bank，不带 salt）n={sum(pos.values())} {dict(sorted(pos.items()))} 最大占比={max(pos.values())/sum(pos.values()):.2f}')
