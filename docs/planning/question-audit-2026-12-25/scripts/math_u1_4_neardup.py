# 近重复题：同单元内（基础+应用）题干相似度 ≥0.75 且正确答案文本相同或数字集合相同
import json,glob,re,difflib,itertools
D='/home/user/lelexue/apps/math/assets/pep/g3a/data/'
for u in (1,2,3,4):
    its=[]
    for f in (D+f'math-g3-unit0{u}-items.json',D+f'math-g3-unit0{u}-apply-items.json'):
        its+=json.load(open(f))['items']
    for a,b in itertools.combinations(its,2):
        sa,sb=a['stem']['text'],b['stem']['text']
        r=difflib.SequenceMatcher(None,sa,sb).ratio()
        na=sorted(re.findall(r'\d+',sa)); nb=sorted(re.findall(r'\d+',sb))
        pure=lambda t: re.fullmatch(r'[0-9 ()+\-−×÷=？:：算一比]*',t) is not None
        if pure(sa.split('：')[-1].strip()) or pure(sb.split('：')[-1].strip()): continue
        if r>=0.8 and ('○' not in sa) and (na==nb or r>=0.9):
            aa=a['options'][a['answer']['index']]['text'] if a.get('options') else ''
            bb=b['options'][b['answer']['index']]['text'] if b.get('options') else ''
            print(f"{a['id'].split('.',3)[-1]} ~ {b['id'].split('.',3)[-1]}  {r:.2f}  ans:{aa} / {bb}\n    {sa}\n    {sb}")
