#!/usr/bin/env python3
"""给索引里有常速、没有慢速档的词句补慢速（WSOLA 0.7，只变速不变音高），登记 slow|键。重跑只补缺的。"""
import json, os, sys, wave
sys.path.insert(0, os.path.dirname(__file__))
from gen_slow_audio import read, stretch
A = os.path.join(os.path.dirname(__file__), '..', 'assets/audio')
p = os.path.join(A, 'audio_index.json')
idx = json.load(open(p, encoding='utf-8'))
os.makedirs(os.path.join(A, 'slow'), exist_ok=True)
n = 0
for k, f in list(idx.items()):
    if k.startswith('slow|') or ('slow|' + k) in idx:
        continue
    dst = os.path.join(A, 'slow', os.path.basename(f))
    if not os.path.exists(dst):
        sr, x = read(os.path.join(A, f))
        y = stretch(x, 0.7)
        with wave.open(dst, 'wb') as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes(y.tobytes())
        n += 1
    idx['slow|' + k] = 'slow/' + os.path.basename(f)
json.dump(idx, open(p, 'w', encoding='utf-8'), ensure_ascii=False, indent=2)
open(p, 'a').write('\n')
print('new slow files', n)
