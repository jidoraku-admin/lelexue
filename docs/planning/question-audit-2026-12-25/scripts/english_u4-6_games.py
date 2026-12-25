"""U4-6 游戏数据：match_clear 棋盘格数 vs 词对数（不足则游戏取不到数据）、词对与 unitN.json 词表一致、shop_stall 订单句 vs wants 数量、guess_sort 分组一致、sentence_tap/ruin_puzzle 句子在本单元及之前句型里、各游戏各单元是否有数据。python3 -I 运行。"""
import json,os,re
P='/home/user/lelexue/apps/english/assets/'
D=P+'data/pep/'
num={'one':1,'two':2,'three':3,'four':4,'five':5,'six':6,'seven':7,'eight':8,'nine':9,'ten':10}
W={}
for u in range(1,7):
    d=json.load(open(f'{D}unit{u}.json'))
    W[u]={w['en']:w['zh'] for w in d['words']}
    W[f's{u}']=set(s.rstrip() for s in d['sentences'])
mc=json.load(open(D+'match_clear.json'))['units']
for u in (4,5,6):
    v=mc[f'unit{u}']; r,c=v['grid']
    need=r*c//2
    print(f'match_clear unit{u}: 格={r*c} 需词对={need} 实有={len(v["pairs"])}', '←不足，matchClearFromJson 返回 null，游戏无数据' if len(v['pairs'])<need else '')
    for p in v['pairs']:
        if p['en'] not in W[u]: print('  词不在本单元词表',p['en'])
        elif W[u][p['en']]!=p['zh']: print('  释义与词表不同',p['en'],p['zh'],W[u][p['en']])
        if not os.path.exists(P+f'art/pep/words/{p["img"]}.svg'): print('  缺图',p['img'])
for cand in ('green','red','yellow'):
    print('候选补对 svg 存在：',cand,os.path.exists(P+f'art/pep/words/{cand}.svg'))
ss=json.load(open(D+'shop_stall.json'))['units']['unit6']
for o in ss['orders']:
    m=re.match(r'How many (\w+)\? (\w+)\.',o['sentence']); fruit=m.group(1).rstrip('s'); n=num[m.group(2).lower()]
    if o['wants']!={fruit:n}: print('SHOP MISMATCH',o)
    if fruit not in [s['id'] for s in ss['shelf']]: print('货架无',fruit)
print('shop_stall 订单',len(ss['orders']),'条，数量分布',sorted(list(o['wants'].values())[0] for o in ss['orders']))
gs=json.load(open(D+'guess_sort.json'))['units']
for u in (4,5,6):
    for s in gs[f'unit{u}']['sets']:
        gids={g['id'] for g in s['groups']}
        for it in s['items']:
            if it['group'] not in gids: print('GROUP?',it)
print('guess_sort 组内项数',{u:[ (g['id'],sum(1 for i in s['items'] if i['group']==g['id'])) for s in gs[f'unit{u}']['sets'] for g in s['groups']] for u in (4,5,6)})
st=json.load(open(D+'sentence_tap.json'))['units']
rp=json.load(open(D+'ruin_puzzle.json'))['units']
for u in (4,5,6):
    known=set()
    for k in range(1,u+1): known|=W[f's{k}']
    for it in st[f'unit{u}']['items']:
        if it['en'] not in known: print('sentence_tap 句子不在 unit 句型表',u,it['en'])
    for p in rp[f'unit{u}']['passages']:
        for ch in p['chunks']:
            if ch not in known: print('ruin_puzzle 块不在 unit 句型表',u,p['id'],ch)
print('各游戏有数据的单元：')
for f in ('match_clear','sentence_tap','listen_place','guess_sort','shop_stall','dialogue_play','exam_hall','ruin_puzzle','read_along_score'):
    print(' ',f,sorted(json.load(open(D+f+'.json'))['units']))
