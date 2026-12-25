import json,glob,os,sys
D='/home/user/lelexue/apps/math/assets/pep/g3a/data/'
out=sys.argv[1] if len(sys.argv)>1 else '/tmp/dump'
os.makedirs(out,exist_ok=True)
for f in sorted(glob.glob(D+'*unit0[1-4]*')):
    d=json.load(open(f)); n=os.path.basename(f)
    L=[]
    for i,it in enumerate(d['items']):
        if 'stem' in it:
            o=it.get('options')
            a=it['answer']
            L.append(f"[{i+1}] {it['id'].split('.')[-1]} {it['itemType']} kp={it['knowledgePoints']}\n  Q: {it['stem']['text']}")
            if o:
                for j,x in enumerate(o): L.append(f"   {'ABCDEF'[j]}{'*' if a.get('index')==j else ' '} {x['text']}")
            if a.get('kind')!='choice' or not o: L.append(f"  ANS: {a}")
            L.append(f"  EXP: {it['explanation']['text']}")
            L.append(f"  HINT: {it['params']}")
        else:
            L.append(f"[{i+1}] "+json.dumps(it,ensure_ascii=False))
    open(out+'/'+n.replace('.json','.txt'),'w').write('\n'.join(L))
