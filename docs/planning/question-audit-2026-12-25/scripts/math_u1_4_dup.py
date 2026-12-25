# 跨文件（同一单元的基础题 vs 应用题）重复/近重复题：题干完全相同，或去掉标点空白后相同；并给出选项也相同的
import json,glob,os,re,collections
D='/home/user/lelexue/apps/math/assets/pep/g3a/data/'
seen=collections.defaultdict(list)
for f in sorted(glob.glob(D+'*unit0[1-4]-items.json')+glob.glob(D+'*unit0[1-4]-apply-items.json')):
    for it in json.load(open(f))['items']:
        k=re.sub(r'[\s，。？！、：:；（）()「」“”"\'?]','',it['stem']['text'])
        seen[k].append((it['id'].split('.',3)[-1],it['stem']['text'],[o['text'] for o in it.get('options',[])]))
n=0
for k,v in seen.items():
    if len(v)>1:
        n+=1; print([x[0] for x in v],v[0][1])
print('重复组',n)
