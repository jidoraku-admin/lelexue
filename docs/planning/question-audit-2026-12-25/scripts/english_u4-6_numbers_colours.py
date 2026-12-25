"""U4-6 数字/颜色/词义一致性：解析里「英文词 是 中文/数字」与词表（unit4-6.json）对照；U6 数字题的听力原文与答案数字对照；judge_passage 中答案人名是否出现在对话里。python3 -I 运行。"""
import json,re
P='/home/user/lelexue/apps/english/assets/data/pep/'
W={}
for u in (1,2,3,4,5,6):
    for w in json.load(open(f'{P}unit{u}.json'))['words']: W.setdefault(w['en'].lower(),set()).add(w['zh'])
num={'one':1,'two':2,'three':3,'four':4,'five':5,'six':6,'seven':7,'eight':8,'nine':9,'ten':10}
cn={'一':1,'二':2,'两':2,'三':3,'四':4,'五':5,'六':6,'七':7,'八':8,'九':9,'十':10}
B=P+'question_bank/'
for u in (4,5,6):
  for t in ('choose','listen_choose','complete_dialogue','judge_passage','transform'):
    for q in json.load(open(f'{B}unit{u}_{t}.json'))['questions']:
      qid=f'u{u}_{t}:{q["id"][-5:]}'; ex=q['explanation']['text']
      # 解析里 "X 是 Y"
      for m in re.finditer(r"\b([A-Za-z']+) 是 (\d+|[一二三四五六七八九十])",ex):
          w=m.group(1).lower(); v=m.group(2); n=int(v) if v.isdigit() else cn[v]
          if w in num and num[w]!=n: print('NUM MISMATCH',qid,m.group(0))
      for m in re.finditer(r"\b([A-Za-z']+) 是([一-鿿；、]+)",ex):
          w=m.group(1).lower(); z=m.group(2)
          if w in W and not any(z.startswith(x.split('；')[0]) or x.split('；')[0] in z for x in W[w]): print('WORD GLOSS DIFF',qid,w,z,W[w])
      # 听力/题干数字词 vs 答案
      if 'options' in q:
          ans=q['options'][q['answer']['index']]['text']
          src=(q['stem'].get('audio') or '')+' '+q['stem']['text']
          nums=[num[w] for w in re.findall(r'[a-z]+',src.lower()) if w in num]
          digs=re.findall(r'\d+',ans)
          if len(set(nums))==1 and digs and int(digs[0])!=nums[0] and u==6 and t in('listen_choose','judge_passage'): print('LISTEN NUM?',qid,src[:60],ans)
      # judge_passage：答案若是人名，须是对话说话人
      if t=='judge_passage':
          stem=q['stem']['text']; ans=q['options'][q['answer']['index']]['text']
          speakers=set(re.findall(r'^([A-Z][A-Za-z ]+):',stem,re.M))
          if ans in ('Sarah','Mike','Wu Binbin','Chen Jie') and ans not in speakers: print('ANSWER NOT A SPEAKER',qid,ans,speakers)
          q_line=stem.split('\n')[-1]
          for nm in ('Sarah','Mike','Wu Binbin','Chen Jie'):
              if q_line.startswith(nm) and nm not in speakers: print('QUESTION ASKS NON-SPEAKER',qid,q_line,speakers)
              if nm in ex and nm not in speakers and nm not in stem: print('EXPL NAMES NON-SPEAKER',qid,nm,'|',ex)
      # 解析里的发言人与对话中该句的发言人是否一致
      if t=='judge_passage':
          stem=q['stem']['text']
          for m in re.finditer(r"([A-Z][A-Za-z ]+) (?:说|回答) ([^，。]+)",ex):
              nm,sent=m.group(1),m.group(2).strip()
              for line in stem.split('\n'):
                  if sent.rstrip('.') in line and ':' in line:
                      sp=line.split(':')[0]
                      if sp!=nm: print('EXPL SPEAKER MISMATCH',qid,f'解析说 {nm}，对话里是 {sp}',sent)
print('done')
