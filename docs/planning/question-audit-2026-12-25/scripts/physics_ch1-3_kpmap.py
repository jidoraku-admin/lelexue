# tool/kp_questions.json 第1-3章条目校验：引用的题是否存在（bank#N 为 1 起的序号；physics.* 为题 id）。
# 该文件不含题目文字，只在 tool/gen_lesson_kp_map.py 与 test/lesson_kp_map_test.dart 中使用，产品运行时不加载。
import json,glob,os
A='/home/user/lelexue/apps/physics/'
B=A+'assets/pep/g8a/data/'
ids=set(); banks={}
for f in glob.glob(B+'*.json'):
    d=json.load(open(f)); b=os.path.basename(f)[:-5].replace('_','-') if False else os.path.basename(f)[:-5]
    for it in d.get('items',[]) if isinstance(d,dict) else []: ids.add(it['id'])
    if isinstance(d,dict) and isinstance(d.get('questions'),list): banks[b]=len(d['questions']); banks[b.replace('_','-')]=len(d['questions'])
kq=json.load(open(A+'tool/kp_questions.json'))['points']
n=miss=0
for ref,lst in kq.items():
    if ref[0] not in '123': continue
    for q in lst:
        n+=1
        if '#' in q:
            b,k=q.split('#'); ok=b in banks and 1<=int(k)<=banks[b]
        else: ok=q in ids
        if not ok: miss+=1; print('缺',ref,q)
print('第1-3章映射引用',n,'条，缺失',miss)
