# 导出物理第1-3章标准题库(items格式)为易读文本: python3 -I physics_ch1-3_dump.py > /tmp/pq/items.txt
import json,glob,os
B='/home/user/lelexue/apps/physics/assets/pep/g8a/data/'
def short(i): return i.split('.')[-1]
for f in sorted(glob.glob(B+'ch0[123]*.json')):
    d=json.load(open(f))
    if not isinstance(d,dict) or 'items' not in d: continue
    print('#####',os.path.basename(f),len(d['items']))
    for n,it in enumerate(d['items']):
        a=it['answer']; opts=it.get('options')
        print(f"[{short(it['id'])}|{n}|{it['itemType']}|L{it['level']}] {it['stem']['text']}")
        if opts:
            for k,o in enumerate(opts):
                print(f"   {'ABCD'[k]}{'*' if a.get('index')==k else ' '} {o['text']}")
        print('   ANS',json.dumps(a,ensure_ascii=False),'PAR',json.dumps(it.get('params'),ensure_ascii=False) if it.get('params') else '')
        print('   EXP',it['explanation']['text'])
