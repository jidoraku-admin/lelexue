#!/usr/bin/env python3
"""按 docs/data/chinese-story-ch1-voice-manifest.json 用 Piper（离线开源 TTS）生成第 1 章配音。

依据：决定 0068（方案参照）、0026（AI 配音，上线前总监验收）。CH-03-f（语文-23）。
用法：gen_ch1_voice.py --voices-dir <Piper 模型目录> --out apps/chinese/assets/tongbian/g3a/voice/ch1
依赖：piper-tts、ffmpeg、ffprobe。只处理脚本化剧情文本，不含学生数据。
玩家占位符处不读名字，留 GAP_SEC 停顿（名字由界面显示）。
"""
import argparse
import datetime
import json
import os
import subprocess
import sys
import tempfile

MODEL = "zh_CN-huayan-medium"
PLAYER = "{玩家}"
# 角色 -> length_scale（>1 更慢）；旁白略慢，便于三年级学生跟读
ROLES = {"旁白": 1.1, "小芽": 1.0}
DEFAULT_SCALE = 1.1
GAP_SEC = 0.6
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


def synth(model, text, scale, path):
    run([sys.executable, "-m", "piper", "-m", model, "-f", path,
         "--length-scale", f"{scale:.2f}"],
        input=text.encode(), capture_output=True)


def render(model, text, scale, raw, td, lid):
    """合成一行；玩家占位符处插入静音。"""
    parts = [x.strip() for x in text.split(PLAYER)]
    if len(parts) == 1:
        synth(model, parts[0], scale, raw)
        return
    sil = os.path.join(td, "sil.wav")
    run(["ffmpeg", "-y", "-loglevel", "error", "-f", "lavfi", "-i",
         "anullsrc=r=22050:cl=mono", "-t", str(GAP_SEC), sil])
    seq = []
    for k, part in enumerate(parts):
        if k > 0:
            seq.append(sil)
        if part:
            w = os.path.join(td, f"{lid}-{k}.wav")
            synth(model, part, scale, w)
            seq.append(w)
    lst = os.path.join(td, f"{lid}.txt")
    with open(lst, "w", encoding="utf-8") as lf:
        for x in seq:
            lf.write(f"file '{x}'\n")
    run(["ffmpeg", "-y", "-loglevel", "error", "-f", "concat", "-safe", "0",
         "-i", lst, "-ar", "22050", "-ac", "1", raw])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--manifest", default="docs/data/chinese-story-ch1-voice-manifest.json")
    ap.add_argument("--voices-dir", required=True)
    ap.add_argument("--out", default="apps/chinese/assets/tongbian/g3a/voice/ch1")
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
            render(model, ln["text"], scale, raw, td, ln["id"])
            out = os.path.join(a.out, mp3)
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
    actual = {f for f in os.listdir(a.out) if f.endswith(".mp3")}
    if actual != expected:
        errors.append(f"文件名与 manifest 不一致：多 {sorted(actual - expected)} 缺 {sorted(expected - actual)}")
    if total > TOTAL_BYTES:
        errors.append(f"总大小 {total} 字节超过上限")
    with open(os.path.join(a.out, "SOURCES.md"), "w", encoding="utf-8") as f:
        f.write("# 第 1 章配音来源（0026、0068）\n\n")
        f.write(f"工具：Piper TTS（MIT，离线，GitHub Actions 生成），声线 {MODEL}；人工修改：无。\n\n")
        f.write("玩家占位符处留空停顿；第 5、7 行只读引导语。\n\n")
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
