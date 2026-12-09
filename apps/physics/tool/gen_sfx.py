#!/usr/bin/env python3
"""物理首关音效生成器（PH-101-b，决定 0026：物理对话自制）。
纯正弦合成，无外部素材，版权归本项目；运行：python3 tool/gen_sfx.py
"""
import math
import pathlib
import struct
import wave

RATE = 22050
OUT = pathlib.Path(__file__).resolve().parent.parent / "assets" / "audio"


def tone(notes, vol=0.35):
    """notes: [(频率Hz, 时长s)]；每个音带 10ms 起音与指数衰减，避免爆音。"""
    frames = []
    for f, d in notes:
        n = int(RATE * d)
        for i in range(n):
            t = i / RATE
            env = min(1.0, t / 0.01) * math.exp(-3.0 * t / d)
            frames.append(vol * env * math.sin(2 * math.pi * f * t))
    return frames


def save(name, samples):
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(
            b"".join(
                struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples
            )
        )


# 首次正确读数：C5-E5-G5 上行三音（约 0.66s，明亮不刺耳）
save("sfx_first_correct.wav", tone([(523.25, 0.18), (659.25, 0.18), (783.99, 0.30)]))
# 普通读对：单音短促（约 0.2s）
save("sfx_correct.wav", tone([(659.25, 0.20)]))
# 读错：低而柔的两音下行（约 0.43s），不用尖锐音
save("sfx_wrong.wav", tone([(293.66, 0.18), (261.63, 0.25)], vol=0.25))
# 关卡通过：C5-E5-G5-C6（约 0.94s）
save(
    "sfx_level_pass.wav",
    tone([(523.25, 0.18), (659.25, 0.18), (783.99, 0.18), (1046.5, 0.40)]),
)
