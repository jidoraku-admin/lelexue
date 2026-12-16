#!/usr/bin/env python3
"""由 Unit 1 词汇卡的正常音生成慢速音（EN-T-253，A4）。纯 Python，无需 ffmpeg。

做法：重叠相加（OLA）时间拉伸，速度 0.7 倍，音高基本不变；输出到 assets/audio/slow/<同名>.wav。
只处理脚本化的单词配音，不含学生数据。
用法：python3 apps/english/tool/gen_u1_slow_audio.py
"""
import array
import math
import os
import re
import wave

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.join(HERE, "..")
RATE = 0.7  # 速度倍数，与 ListeningSpeed.slow 一致


def stretch(samples, sr, rate):
    """WSOLA 简化版：固定帧长 + 在小范围内搜索最相似的拼接点。"""
    frame = int(sr * 0.04)
    hop_out = frame // 2
    hop_in = int(hop_out * rate)
    search = int(sr * 0.008)
    win = [0.5 - 0.5 * math.cos(2 * math.pi * i / frame) for i in range(frame)]
    n_frames = max(1, (len(samples) - frame) // hop_in + 1)
    out = [0.0] * (n_frames * hop_out + frame)
    norm = [0.0] * len(out)
    prev_tail = None
    for k in range(n_frames):
        pos = k * hop_in
        best = pos
        if prev_tail is not None:
            lo, hi = max(0, pos - search), min(len(samples) - frame, pos + search)
            best_score = None
            for cand in range(lo, hi + 1, 2):
                score = sum(prev_tail[i] * samples[cand + i] for i in range(0, hop_out, 4))
                if best_score is None or score > best_score:
                    best_score, best = score, cand
        seg = samples[best:best + frame]
        if len(seg) < frame:
            seg = seg + [0] * (frame - len(seg))
        o = k * hop_out
        for i in range(frame):
            out[o + i] += seg[i] * win[i]
            norm[o + i] += win[i]
        nxt = best + hop_out
        prev_tail = samples[nxt:nxt + hop_out]
        if len(prev_tail) < hop_out:
            prev_tail = prev_tail + [0] * (hop_out - len(prev_tail))
    return [out[i] / norm[i] if norm[i] > 1e-6 else 0.0 for i in range(len(out))]


def main():
    src = open(os.path.join(APP, "lib", "domain", "vocab_card.dart"), encoding="utf-8").read()
    files = sorted(set(re.findall(r"audioAsset: 'assets/audio/([^']+\.wav)'", src)))
    out_dir = os.path.join(APP, "assets", "audio", "slow")
    os.makedirs(out_dir, exist_ok=True)
    for name in files:
        with wave.open(os.path.join(APP, "assets", "audio", name)) as w:
            assert w.getnchannels() == 1 and w.getsampwidth() == 2
            sr = w.getframerate()
            raw = array.array("h")
            raw.frombytes(w.readframes(w.getnframes()))
        res = stretch(list(raw), sr, RATE)
        pcm = array.array("h", (max(-32768, min(32767, int(round(v)))) for v in res))
        with wave.open(os.path.join(out_dir, name), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(sr)
            w.writeframes(pcm.tobytes())
    print(len(files), "slow wav written")


if __name__ == "__main__":
    main()
