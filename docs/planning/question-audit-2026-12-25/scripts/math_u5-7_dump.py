import json,glob,sys,os
D='/home/user/lelexue/apps/math/assets/pep/g3a/data/'
out=sys.argv[1]
os.makedirs(out,exist_ok=True)
for f in sorted(glob.glob(D+'math-g3-unit0[567]*.json')):
    d=json.load(open(f)); items=d.get('items') or d.get('candidates')
    L=[]
    for n,it in enumerate(items):
        if 'stem' in it:
            o=it['options']; a=it['answer']['index']
            s=f"{it['id'][-8:]} {it['knowledgePoints'][0][-4:]} | {it['stem']['text']} | "+' / '.join(('*' if i==a else '')+x['text'] for i,x in enumerate(o))+f" | 解:{it['explanation']['text']} | 示:{it['params'].get('hint','')}"
        else:
            s=json.dumps({k:v for k,v in it.items() if k not in('itemType','subject')},ensure_ascii=False)
        L.append(s)
    open(out+'/'+os.path.basename(f)[8:-5]+'.txt','w').write('\n'.join(L))
