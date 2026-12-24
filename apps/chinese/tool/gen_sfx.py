#!/usr/bin/env python3
"""CH-138：碎片拼词音效（原创合成，纯正弦，均 < 0.5 秒、音量柔和）。
用法：python3 tool/gen_sfx.py  → assets/audio/*.wav"""
import math
import os
import struct
import wave

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'audio')


def tone(notes, vol=0.25):
    data = []
    for freq, dur in notes:
        n = int(SR * dur)
        for i in range(n):
            env = min(1, i / (SR * 0.01)) * min(1, (n - i) / (SR * 0.06))
            data.append(vol * env * math.sin(2 * math.pi * freq * i / SR))
    return data


def save(name, data):
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, name), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b''.join(struct.pack('<h', int(s * 32767)) for s in data))


save('frag_pick.wav', tone([(660, 0.07)]))  # 点碎片：轻短一声
save('frag_struck.wav', tone([(523, 0.1), (659, 0.1), (784, 0.16)]))  # 拼成词：上行三音
save('frag_bounce.wav', tone([(330, 0.12), (262, 0.18)]))  # 退回：低音下行，不尖锐
