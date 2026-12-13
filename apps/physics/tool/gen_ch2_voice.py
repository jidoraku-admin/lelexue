#!/usr/bin/env python3
"""按 docs/data/physics-ch2-voice-manifest.json 用 Piper（离线开源 TTS）生成第 2 章「回声山谷」配音。

依据：决定 0068（方案参照）、0026（AI 配音，上线前总监验收）。PH-206（物理-32）。
用法：gen_ch2_voice.py --voices-dir <Piper 模型目录> --out apps/physics/assets/voice/ch2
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
# 角色 -> length_scale（>1 更慢）；旁白略慢，便于初中学生听清
ROLES = {"旁白": 1.1}
DEFAULT_SCALE = 1.1
EDGE_MS = 150
MAX_SEC = 18.0  # 兜底；每行另按 manifest 的 max_seconds 校验
MAX_BYTES = 80 * 1024
TOTAL_BYTES = 2 * 1024 * 1024


def run(cmd, **kw):
    return subprocess.run(cmd, check=True, **kw)


def duration(p):
    out = run(["ffprobe", "-v", "error", "-show_entries", "format=duration",
               "-of", "csv=p=0", p], capture_output=True, text=True).stdout
    return float(out.strip())


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--manifest", default="docs/data/physics-ch2-voice-manifest.json")
    ap.add_argument("--voices-dir", required=True)
    ap.add_argument("--out", default="apps/physics/assets/voice/ch2")
    a = ap.parse_args()
    with open(a.manifest, encoding="utf-8") as f:
        m = json.load(f)
    os.makedirs(a.out, exist_ok=True)
    model = os.path.join(a.voices_dir, MODEL + ".onnx")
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
            out = os.path.join(a.out, mp3)
            af = (f"adelay={EDGE_MS}|{EDGE_MS},apad=pad_dur={EDGE_MS / 1000},"
                  "loudnorm=I=-16:TP=-1.5:LRA=7")
            run(["ffmpeg", "-y", "-loglevel", "error", "-i", raw, "-af", af,
                 "-ar", "24000", "-ac", "1", "-b:a", "64k", out])
            dur, size = duration(out), os.path.getsize(out)
            total += size
            limit = min(MAX_SEC, float(ln.get("max_seconds", MAX_SEC)))
            if dur > limit:
                errors.append(f"{mp3}: 时长 {dur:.2f}s 超过 {limit}s")
            if size > MAX_BYTES:
                errors.append(f"{mp3}: {size} 字节超过单文件上限")
            rows.append((ln["id"], ln["role"], dur, size))
    actual = {f for f in os.listdir(a.out) if f.endswith(".mp3")}
    if actual != expected:
        errors.append(f"文件名与 manifest 不一致：多 {sorted(actual - expected)} 缺 {sorted(expected - actual)}")
    if total > TOTAL_BYTES:
        errors.append(f"总大小 {total} 字节超过上限")
    with open(os.path.join(a.out, "SOURCES.md"), "w", encoding="utf-8") as f:
        f.write("# 第 2 章配音来源（0026、0068）\n\n")
        f.write(f"工具：Piper TTS（MIT，离线，GitHub Actions 生成），声线 {MODEL}；人工修改：无。\n\n")
        f.write(f"生成日期：{datetime.date.today().isoformat()}\n\n")
        f.write("| 编号 | 角色 | 时长(s) | 大小(B) |\n|---|---|---|---|\n")
        for i, r, d, s in rows:
            f.write(f"| {i} | {r} | {d:.2f} | {s} |\n")
    if errors:
        print("生成校验失败：\n" + "\n".join(errors), file=sys.stderr)
        sys.exit(1)
    print(f"OK：{len(rows)} 个文件，合计 {total} 字节")


if __name__ == "__main__":
    main()
