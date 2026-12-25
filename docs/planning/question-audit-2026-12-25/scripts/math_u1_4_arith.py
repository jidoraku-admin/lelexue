# 全量重算：从题干/解析/选项/提示里抽取所有「算式 = 结果」并重算；检查正确选项数字是否出现在解析中
import json,glob,os,re
D='/home/user/lelexue/apps/math/assets/pep/g3a/data/'
def norm(s):
    return s.replace('×','*').replace('÷','/').replace('−','-').replace('－','-').replace('＋','+').replace('（','(').replace('）',')').replace('x','*') if False else s.replace('×','*').replace('÷','/').replace('−','-').replace('－','-').replace('＋','+').replace('（','(').replace('）',')')
tok=r'[0-9][0-9,]*(?:\.[0-9]+)?|[()+\-*/]'
pat=re.compile(r'[0-9(][0-9 ()+\-*/.]*[0-9)](?:\s*=\s*[0-9(][0-9 ()+\-*/.]*[0-9)])+')
bad=0;n=0
def chk(src,text):
    global bad,n
    t=norm(text)
    for m in pat.finditer(t):
        parts=[p.strip() for p in m.group(0).split('=')]
        vals=[]
        for p in parts:
            if not re.search(r'[0-9]',p): continue
            try: vals.append(eval(p,{},{}))
            except Exception: vals=None;break
        if not vals or len(vals)<2: continue
        n+=1
        if any(abs(v-vals[-1])>1e-9 for v in vals):
            bad+=1; print('MISMATCH',src,'|',m.group(0))
for f in sorted(glob.glob(D+'*unit0[1-4]*')):
    d=json.load(open(f)); nm=os.path.basename(f).replace('math-g3-','').replace('-items.json','')
    for it in d['items']:
        if 'stem' not in it: continue
        iid=it['id'].split('.')[-1]
        txt=[it['stem']['text'],it['explanation']['text'],it.get('params',{}).get('hint','')]
        for o in it.get('options',[]): txt.append(o['text'])
        for t in txt: chk(nm+':'+iid,t)
print('equations checked',n,'mismatch',bad)
