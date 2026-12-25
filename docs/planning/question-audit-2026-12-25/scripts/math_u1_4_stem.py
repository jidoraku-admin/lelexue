# 纯算式题干「a op b = ？」重算并与正确选项比较；正确选项数字是否出现在解析里
import json,glob,os,re
D='/home/user/lelexue/apps/math/assets/pep/g3a/data/'
def ev(s):
    s=s.replace('×','*').replace('÷','/').replace('−','-').replace('（','(').replace('）',')')
    return eval(s)
pure=re.compile(r'^\s*([0-9 ()+\-−×÷*/（）]+?)\s*=\s*[？?]\s*$')
nums=lambda t: re.findall(r'\d+(?:\.\d+)?',t.replace(',',''))
n1=n2=0
for f in sorted(glob.glob(D+'*unit0[1-4]*')):
    d=json.load(open(f)); nm=os.path.basename(f).replace('math-g3-','').replace('-items.json','')
    for it in d['items']:
        if 'stem' not in it or not it.get('options'): continue
        iid=nm+':'+it['id'].split('.')[-1]
        st=it['stem']['text']; ok=it['options'][it['answer']['index']]['text']; ex=it['explanation']['text']
        m=pure.match(st)
        if m:
            n1+=1
            v=ev(m.group(1))
            if str(int(v)) not in nums(ok): print('PURE-MISMATCH',iid,st,'ans',ok,'calc',v)
        nn=nums(ok)
        if nn and not all(x in nums(ex)+nums(st) for x in nn):
            n2+=1; print('ANS-NUM-NOT-IN-EXP',iid,'|',st[:50],'|ans:',ok,'|exp:',ex[:80])
print('pure',n1,'flag',n2)
