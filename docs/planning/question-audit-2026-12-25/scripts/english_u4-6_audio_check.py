"""U4-6 听选题 audio、match_clear audio、shop_stall audio、sentence_tap 句子是否在 audio_index.json 且 wav 存在（缺则静默无声）。python3 -I 运行。"""
import json,os
A='/home/user/lelexue/apps/english/assets/'
idx=json.load(open(A+'audio/audio_index.json'))
def chk(src,t):
    f=idx.get(t)
    if f is None: print('NO INDEX',src,repr(t))
    elif not os.path.exists(A+'audio/'+f): print('NO FILE',src,repr(t),f)
B=A+'data/pep/'
for u in (4,5,6):
    for q in json.load(open(f'{B}question_bank/unit{u}_listen_choose.json'))['questions']:
        chk(f'u{u} {q["id"][-5:]}',q['stem']['audio'])
d=json.load(open(B+'match_clear.json'))['units']
for u in ('unit4','unit5','unit6'):
    for p in d[u]['pairs']: chk('match_clear '+u,p['audio'])
d=json.load(open(B+'shop_stall.json'))['units']['unit6']
for o in d['orders']: chk('shop_stall',o['audio'])
d=json.load(open(B+'sentence_tap.json'))['units']
for u in ('unit4','unit5','unit6'):
    for it in d[u]['items']: chk('sentence_tap '+u,it['en'])
print('audio check done')
