# 物理对话自制音效（PH-101-b，0026：音效不走 S-41）。纯合成正弦波，无第三方素材。
# 用法：python3 tool/gen_sfx.py  → 写入 assets/audio/*.wav（16-bit 单声道 22.05kHz）
import math
import os
import struct
import wave

SR = 22050


def tone(notes, vol=0.4):
    out = []
    for f, d in notes:
        n = int(SR * d)
        for i in range(n):
            env = min(1, i / 200) * min(1, (n - i) / 600) * math.exp(-2.5 * i / n)
            out.append(vol * env * math.sin(2 * math.pi * f * i / SR))
    return out


def save(name, samples):
    d = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'audio')
    os.makedirs(d, exist_ok=True)
    with wave.open(os.path.join(d, name), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b''.join(struct.pack('<h', int(s * 32767)) for s in samples))


save('sfx_correct.wav', tone([(659.25, .12), (783.99, .18)]))
save('sfx_first_correct.wav', tone([(523.25, .1), (659.25, .1), (783.99, .1), (1046.5, .3)]))
save('sfx_wrong.wav', tone([(330, .18)], 0.25))
