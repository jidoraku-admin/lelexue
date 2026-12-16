#!/usr/bin/env python3
"""由正常语速配音生成「慢速」档（EN-T-253，对标 A4）。

用 WSOLA 时间拉伸，只变速度、不变音高；纯标准库，离线运行，不含学生数据。
用法：gen_slow_audio.py --assets apps/english/assets [--rate 0.7]
读取 lib/domain/vocab_card.dart 里的 audioAsset，输出 assets/audio/slow/<同名>.wav，
并在 audio_index.json 中登记键 "slow|<原键>"。
"""
import argparse
import array
import json
import math
import os
import re
import wave

FRAME = 1024
HOP_OUT = 512
SEARCH = 256
DEC = 8
WIN = [0.5 - 0.5 * math.cos(2 * math.pi * i / FRAME) for i in range(FRAME)]


def read(path):
    with wave.open(path, "rb") as w:
        assert w.getnchannels() == 1 and w.getsampwidth() == 2
        return w.getframerate(), array.array("h", w.readframes(w.getnframes()))


def stretch(x, rate):
    n0 = len(x)
    out_len = int(n0 / rate)
    if n0 < FRAME * 2:
        x = array.array("h", x) + array.array("h", [0] * (FRAME * 2 - n0))
    n = len(x)
    out = [0.0] * (out_len + FRAME * 2)
    norm = [0.0] * len(out)
    hop_in = HOP_OUT * rate
    pos_out = 0
    k = 0
    prev = 0
    while pos_out < out_len:
        nominal = int(k * hop_in)
        if k == 0:
            start = 0
        else:
            target = prev + HOP_OUT
            best, start = -1e30, nominal
            lo = max(0, nominal - SEARCH)
            hi = min(n - FRAME, nominal + SEARCH)
            for s in range(lo, hi + 1, 4):
                c = 0
                for i in range(0, FRAME, DEC):
                    if target + i >= n:
                        break
                    c += x[s + i] * x[target + i]
                if c > best:
                    best, start = c, s
        start = max(0, min(start, n - FRAME))
        for i in range(FRAME):
            out[pos_out + i] += x[start + i] * WIN[i]
            norm[pos_out + i] += WIN[i]
        prev = start
        pos_out += HOP_OUT
        k += 1
    res = array.array("h")
    for i in range(out_len):
        v = out[i] / norm[i] if norm[i] > 1e-6 else 0.0
        res.append(max(-32768, min(32767, int(v))))
    return res


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--assets", required=True)
    ap.add_argument("--rate", type=float, default=0.7)
    a = ap.parse_args()
    card = os.path.join(a.assets, "..", "lib/domain/vocab_card.dart")
    src = open(card, encoding="utf-8").read()
    files = re.findall(r"audioAsset: 'assets/audio/([a-z0-9-]+)\.wav'", src)
    idx_path = os.path.join(a.assets, "audio/audio_index.json")
    idx = json.load(open(idx_path, encoding="utf-8"))
    by_file = {}
    for k, v in idx.items():
        if not k.startswith("slow|"):
            by_file.setdefault(v, []).append(k)
    out_dir = os.path.join(a.assets, "audio/slow")
    os.makedirs(out_dir, exist_ok=True)
    for f in files:
        sr, x = read(os.path.join(a.assets, "audio", f + ".wav"))
        y = stretch(x, a.rate)
        with wave.open(os.path.join(out_dir, f + ".wav"), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(sr)
            w.writeframes(y.tobytes())
        for key in by_file.get(f + ".wav", []):
            idx["slow|" + key] = "slow/" + f + ".wav"
        print(f, round(len(x) / sr, 2), "->", round(len(y) / sr, 2))
    with open(idx_path, "w", encoding="utf-8") as fh:
        json.dump(idx, fh, ensure_ascii=False, indent=2, sort_keys=True)
        fh.write("\n")


if __name__ == "__main__":
    main()
