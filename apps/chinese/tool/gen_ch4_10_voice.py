#!/usr/bin/env python3
"""按 docs/data/chinese-story-ch{4..10}-voice-manifest.json 用 Piper（离线开源 TTS）生成第 4～10 章配音。

依据：决定 0068（方案参照）、0026（AI 配音，上线前总监验收）。CH-60-b（语文-163）。
逻辑同 gen_ch3_voice.py，按章循环；校验（时长、大小、文件名与 manifest 一致）不通过则退出码 1。
用法：gen_ch4_10_voice.py --voices-dir <Piper 模型目录> [--chapters 4 5 ...]
输出：apps/chinese/assets/tongbian/g3a/voice/ch<N>/ch<N>-NN.mp3 与 SOURCES.md。
依赖：piper-tts、ffmpeg、ffprobe。只处理脚本化剧情文本，不含学生数据。
"""
import argparse
import datetime
import json
import os
import subprocess
import sys
import tempfile

MODEL = "zh_CN-huayan-medium"
ROLES = {"旁白": 1.1}
DEFAULT_SCALE = 1.0  # 角色台词；旁白略慢，便于学生跟读
EDGE_MS = 150
MAX_SEC = 12.0
MAX_BYTES = 80 * 1024
TOTAL_BYTES = 2 * 1024 * 1024


def run(cmd, **kw):
    return subprocess.run(cmd, check=True, **kw)


def duration(p):
    out = run(["ffprobe", "-v", "error", "-show_entries", "format=duration",
               "-of", "csv=p=0", p], capture_output=True, text=True).stdout
    return float(out.strip())


def gen(voices_dir, ch):
    with open(f"docs/data/chinese-story-ch{ch}-voice-manifest.json", encoding="utf-8") as f:
        m = json.load(f)
    out_dir = f"apps/chinese/assets/tongbian/g3a/voice/ch{ch}"
    os.makedirs(out_dir, exist_ok=True)
    model = os.path.join(voices_dir, MODEL + ".onnx")
    expected, errors, rows, total = set(), [], [], 0
    with tempfile.TemporaryDirectory() as td:
        for ln in m["lines"]:
            name = ln["file"]
            if not name.endswith(".wav"):
                errors.append(f"{ln['id']}: 文件名应为 .wav")
                continue
            mp3 = name[:-4] + ".mp3"
            expected.add(mp3)
            raw = os.path.join(td, name)
            scale = ROLES.get(ln["role"], DEFAULT_SCALE)
            run([sys.executable, "-m", "piper", "-m", model, "-f", raw,
                 "--length-scale", f"{scale:.2f}"],
                input=ln["text"].encode(), capture_output=True)
            out = os.path.join(out_dir, mp3)
            af = (f"adelay={EDGE_MS}|{EDGE_MS},apad=pad_dur={EDGE_MS / 1000},"
                  "loudnorm=I=-16:TP=-1.5:LRA=7")
            run(["ffmpeg", "-y", "-loglevel", "error", "-i", raw, "-af", af,
                 "-ar", "24000", "-ac", "1", "-b:a", "64k", out])
            dur, size = duration(out), os.path.getsize(out)
            total += size
            if dur > MAX_SEC:
                errors.append(f"{mp3}: 时长 {dur:.2f}s 超过 {MAX_SEC}s")
            if size > MAX_BYTES:
                errors.append(f"{mp3}: {size} 字节超过单文件上限")
            rows.append((ln["id"], ln["role"], dur, size))
    actual = {f for f in os.listdir(out_dir) if f.endswith(".mp3")}
    if actual != expected:
        errors.append(f"文件名与 manifest 不一致：多 {sorted(actual - expected)} 缺 {sorted(expected - actual)}")
    if total > TOTAL_BYTES:
        errors.append(f"总大小 {total} 字节超过上限")
    with open(os.path.join(out_dir, "SOURCES.md"), "w", encoding="utf-8") as f:
        f.write(f"# 第 {ch} 章配音来源（0026、0068）\n\n")
        f.write(f"工具：Piper TTS（MIT，离线，GitHub Actions 生成），声线 {MODEL}；人工修改：无。\n\n")
        f.write(f"生成日期：{datetime.date.today().isoformat()}\n\n")
        f.write("| 编号 | 角色 | 时长(s) | 大小(B) |\n|---|---|---|---|\n")
        for i, r, d, s in rows:
            f.write(f"| {i} | {r} | {d:.2f} | {s} |\n")
    if errors:
        print(f"第 {ch} 章生成校验失败：\n" + "\n".join(errors), file=sys.stderr)
        return False
    print(f"OK 第 {ch} 章：{len(rows)} 个文件，合计 {total} 字节")
    return True


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--voices-dir", required=True)
    ap.add_argument("--chapters", type=int, nargs="*", default=list(range(4, 11)))
    a = ap.parse_args()
    ok = [gen(a.voices_dir, c) for c in a.chapters]
    sys.exit(0 if all(ok) else 1)


if __name__ == "__main__":
    main()
