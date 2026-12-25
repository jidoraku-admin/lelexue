"""U4-6 题库、游戏、阅读、字母数据中的英文词是否在「本单元及之前单元教材词表」内；提前（后面单元才学）或词表外的词列出供人工判断。python3 -I 运行。
词表来源：docs/planning/textbook-alignment/english.md 第一节附录 3 各单元目标词 + 各单元正文提到的词（人工誊录）+ 功能词。"""
import json,re,glob,collections
U={}
U[1]="name nice ear hand eye mouth arm can share smile listen help say friend good hello hi bye i'm my am i you oh no ok it's thanks thank we look match are a an the is to too and yes ok what's your what"
U[2]="mum dad grandma grandpa grandfather grandmother mother father me sister family have big cousin brother baby uncle aunt small this that is no it's yes they love each other do how"
U[3]="like dog pet cat fish bird rabbit go zoo fox miss panda red panda cute monkey tiger elephant lion animal giraffe tall fast come in good morning let's run sleep sing hop swim"
U[4]="apple apples banana bananas farm air orange oranges grape grapes school garden gardens need water flower flowers tree trees grass plant plants new sun give us them fresh many things we help can don't do i like the"
U[5]="colour colours orange green red blue make purple brown bear yellow duck sea some pink draw white black what it's it sit down stand up turn around touch ground jump"
U[6]="old five year years one two three four ten six seven eight nine o'clock cut eat cake how many yuan here please that's birthday happy me too have are i'm thank you"
FUNC=set("a an the is are am i you he she it we they this that these those and or but of in on at to for with from my your his her our their me us them do does don't doesn't not no yes can what how where who which when there here too very so oh ok okay please thanks thank".split())
allowed={}
cum=set(FUNC)
for n in range(1,7):
    cum|=set(U[n].split()); allowed[n]=set(cum)
first={}
for n in range(6,0,-1):
    for w in U[n].split(): first[w]=n
def toks(s): return [t.lower().strip("'") for t in re.findall(r"[A-Za-z][A-Za-z']*",s)]
def scan(label,unit,texts):
    bad=collections.defaultdict(list)
    for src,s in texts:
        for t in toks(s):
            if t not in allowed[unit]:
                kind='提前(后面单元才学)' if t in first and first[t]>unit else '词表外'
                bad[(t,kind)].append(src)
    for (t,k),v in sorted(bad.items()): print(f'{label} U{unit} {k} {t!r} <- {sorted(set(v))[:6]}')
B='/home/user/lelexue/apps/english/assets/data/pep/question_bank/'
for u in (4,5,6):
    texts=[]
    for t in ('choose','listen_choose','complete_dialogue','judge_passage','transform'):
        for q in json.load(open(f'{B}unit{u}_{t}.json'))['questions']:
            sid=f'{t}:{q["id"][-5:]}'
            s=q['stem']; texts.append((sid,s.get('text','')));
            if s.get('audio'): texts.append((sid,s['audio']))
            for o in q.get('options',[]): texts.append((sid,o['text']))
            texts.append((sid,q['explanation']['text']))
            for a in q['answer'].get('accepted',[]): texts.append((sid,a))
    scan('qbank',u,texts)
