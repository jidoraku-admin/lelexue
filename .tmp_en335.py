import json
def dump(p,o): open(p,'w').write(json.dumps(o,ensure_ascii=False,indent=1))
p='apps/english/assets/data/pep/question_bank/unit3_choose.json'
d=json.load(open(p))
def q(n,stem,opts,ans,exp):
    return {"id":f"english.g3.pep.u03.ch{n:03d}","itemType":"choose","knowledgePoints":["english.g3.pep.u03.k001"],"level":2,"difficulty":2,"stem":{"text":stem},"options":[{"text":o} for o in opts],"answer":{"kind":"choice","index":ans},"explanation":{"text":exp},"source":{"origin":"original","generator":"manual","reference":"人工编写，依据 pep/unit3.json 句型（EN-T-335 U3 p31）"},"version":1,"status":"draft","validation":"not_checked","lesson":2}
d['questions']+= [
 q(17,"zoo 的意思是？",["动物园","学校","公园"],0,"zoo 是动物园，Let's go to the zoo! 是“我们去动物园吧！”。"),
 q(18,"red panda 是什么动物？",["小熊猫","大熊猫","红狐狸"],0,"red panda 是小熊猫，panda 是大熊猫。"),
 q(19,"动物离得比较远，想问“那是什么？”，可以说？",["What's that?","What's this?","Do you have a pet?"],0,"近处的用 What's this?，远处的用 What's that?。"),
 q(20,"看到可爱的小熊猫，可以说：It's ___.",["cute","fast","tall"],0,"cute 是可爱的，It's cute! 是“真可爱！”。"),
]
dump(p,d)
p='apps/english/assets/learn/pep/unit3.json'
s=open(p).read()
anchor='        {"type": "check", "text": "小检查：选一选。", "check": {"prompt": "指着一头大象'
assert s.count(anchor)==1
new='        {"type": "pattern", "text": "老师说 Let\'s go to the zoo!（我们去动物园吧！）zoo 是动物园。近处的动物问 What\'s this? 远处的动物问 What\'s that? 看到 red panda（小熊猫），可以说 It\'s cute!（真可爱！）", "words": ["zoo", "red panda", "cute"]},\n'
open(p,'w').write(s.replace(anchor,new+anchor))
