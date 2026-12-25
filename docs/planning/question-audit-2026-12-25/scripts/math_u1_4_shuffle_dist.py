# 复刻 packages/shared/lib/question/choice_shuffle.dart（FNV-1a + splitmix32 + Fisher-Yates），
# 以题干文本作种子（unit01/judge.dart displayOptions 用 item.prompt），统计界面实际显示的正确答案位置分布
import json,glob,os,collections
M=0xffffffff
def fnv(s):
    h=0x811c9dc5
    for ch in s.encode('utf-16-le')[::1] and [ord(c) if ord(c)<0x10000 else None for c in s]:
        h^=ch; h=(h*0x01000193)&M
    return h
def shuffle(qid,n,ans):
    state=fnv(qid)&M
    def nxt():
        nonlocal state
        state=(state+0x9e3779b9)&M; z=state
        z=((z^(z>>16))*0x85ebca6b)&M; z=((z^(z>>13))*0xc2b2ae35)&M
        return (z^(z>>16))&M
    sh=list(range(n))
    for i in range(n-1,0,-1):
        j=nxt()%(i+1); sh[i],sh[j]=sh[j],sh[i]
    return sh.index(ans)
D='/home/user/lelexue/apps/math/assets/pep/g3a/data/'
tot=collections.Counter()
for f in sorted(glob.glob(D+'*unit0[1-4]-items.json')+glob.glob(D+'*unit0[1-4]-apply-items.json')):
    c=collections.Counter()
    for it in json.load(open(f))['items']:
        if it.get('options'): c[shuffle(it['stem']['text'],len(it['options']),it['answer']['index'])]+=1
    tot.update(c); print(os.path.basename(f),dict(sorted(c.items())))
print('合计',dict(sorted(tot.items())))
