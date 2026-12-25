# 单位换算题全量重算：题干「a U1 [b U2] 是/合 多少/几 U3」与正确选项比较
import json,glob,re
D='/home/user/lelexue/apps/math/assets/pep/g3a/data/'
L={'毫米':1,'厘米':10,'分米':100,'米':1000,'千米':10**6}
M={'克':1,'千克':1000,'公斤':1000,'吨':10**6}
U=dict(L); U.update(M)
unit='千米|毫米|厘米|分米|千克|公斤|克|吨|米'
pat=re.compile(r'(\d+)\s*(%s)(?:\s*(\d+)\s*(%s))?(?:是|合|等于|＝)?\s*(?:多少|几)\s*(%s)'%(unit,unit,unit))
n=0;bad=0
for f in sorted(glob.glob(D+'*unit03-items.json')+glob.glob(D+'*unit03-apply-items.json')):
    for it in json.load(open(f))['items']:
        st=it['stem']['text']; m=pat.search(st)
        if not m or not it.get('options'): continue
        a,u1,b,u2,tgt=m.groups()
        if u1 in L and tgt not in L or u1 in M and tgt not in M: continue
        v=int(a)*U[u1]+(int(b)*U[u2] if b else 0)
        res=v/U[tgt]
        ans=it['options'][it['answer']['index']]['text']
        nums=re.findall(r'\d+',ans); n+=1
        if not(nums and float(nums[0])==res and tgt in ans):
            bad+=1; print('CHECK',it['id'],st,'->',ans,'calc',res,tgt)
print('单位换算题重算',n,'不一致',bad)
