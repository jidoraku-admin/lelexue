"""重现 UnitLoader._wordQuestion（认词关，由 unitN.json 词表生成，不在题库文件里）的干扰项选取，列出 U4-6 每道生成题，并找出干扰项释义与正确释义共享汉字（可能第二个也对）的题。python3 -I 运行。"""
import json,re
P='/home/user/lelexue/apps/english/assets/data/pep/'
def tokens(zh): return {t for t in re.split(r'[；;，,（）()\s]+',zh) if t}
for u in (4,5,6):
    words=json.load(open(f'{P}unit{u}.json'))['words']
    n=len(words); per=8; qidx=[]
    i=0
    while i<n:
        end=i+per if i+per<n else n
        if n-end<5: end=n
        qidx+=list(range(i,end)); i=end-per; i=i+per if False else i
        i=end if end==n else i
        if end==n: break
        i=end
    # 简化：Dart 里 i=end-wordsPerLevel 再 +=wordsPerLevel，即下一关从 end 开始
    qidx=sorted(set(qidx)) if len(set(qidx))==n else list(range(n))
    cnt=0
    for idx in qidx:
        t=words[idx]; fwd=idx%2==0
        val=lambda w:w['zh'] if fwd else w['en']
        cand=[words[(idx+s)%n] for s in range(1,n)]
        def pick(strict):
            out=[]
            for c in cand:
                if len(out)==3: break
                if val(c)==val(t) or val(c) in out: continue
                if strict and tokens(c['zh'])&tokens(t['zh']): continue
                out.append(val(c))
            return out
        d=pick(True)
        if len(d)<3: d=pick(False)
        cnt+=1
        if fwd:
            shared=[x for x in d if set(re.sub(r'[…；、 ]','',x))&set(re.sub(r'[…；、 ]','',t['zh']))]
            flag=' ← 干扰项与正确释义共享汉字：'+'/'.join(shared) if shared else ''
        else: flag=''
        print(f'U{u} {"英→中" if fwd else "中→英"} {t["en"]}({t["zh"]}) 选项={[val(t)]+d}{flag}')
    print(f'U{u} 生成认词题 {cnt} 道（词 {n} 个）')
