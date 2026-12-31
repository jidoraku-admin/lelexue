#!/usr/bin/env python3
"""用 Piper（离线开源 TTS）为生字卡生成单字读音（CH-73；方案参照 gen_story_voice.py、决定 0068、0026）。

字表取自 --data-dir 下 chinese-learn-unit*.json 的 charCards，不写死字。
输出：<out-root>/<码位十六进制>.mp3 与 SOURCES.md。校验（时长、大小）不通过退出码 1。
用法：gen_char_voice.py --voices-dir <Piper 模型目录> [--data-dir ...] [--out-root ...]
依赖：piper-tts、ffmpeg、ffprobe。只处理字表，不含学生数据。
"""
import argparse
import datetime
import glob
import json
import os
import subprocess
import sys
import tempfile

MODEL = "zh_CN-huayan-medium"
MAX_SEC = 3.0
MAX_BYTES = 20 * 1024
TOTAL_BYTES = 2 * 1024 * 1024


def run(cmd, **kw):
    try:
        return subprocess.run(cmd, check=True, **kw)
    except subprocess.CalledProcessError as e:
        err = e.stderr.decode('utf-8', 'replace') if isinstance(e.stderr, bytes) else (e.stderr or '')
        print('命令失败：', ' '.join(map(str, cmd)), '\n', err[-1500:], file=sys.stderr)
        raise


def collect(data_dir):
    chars = []
    for p in sorted(glob.glob(os.path.join(data_dir, "chinese-learn-unit*.json"))):
        with open(p, encoding="utf-8") as f:
            d = json.load(f)
        for les in d.get("lessons", []):
            cards = les.get("charCards") or {}
            # charCards 是以字为键的对象（课数据现行格式）；兼容旧的列表格式 [{"char": ...}]
            keys = cards.keys() if isinstance(cards, dict) else (c["char"] for c in cards)
            for ch in keys:
                if ch not in chars:
                    chars.append(ch)
    return chars


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--voices-dir", required=True)
    ap.add_argument("--data-dir", default="apps/chinese/assets/tongbian/g3a")
    ap.add_argument("--out-root", default="apps/chinese/assets/tongbian/g3a/voice/chars")
    ap.add_argument("--only", default="", help="只生成这些字（如 叼含啃），其余已有读音不动")
    a = ap.parse_args()
    chars = collect(a.data_dir)
    if a.only:
        chars = [c for c in a.only if '\u4e00' <= c <= '\u9fff']
    if not chars:
        print("未找到任何 charCards", file=sys.stderr)
        sys.exit(1)
    os.makedirs(a.out_root, exist_ok=True)
    model = os.path.join(a.voices_dir, MODEL + ".onnx")
    errors, total, rows = [], 0, []
    with tempfile.TemporaryDirectory() as td:
        for ch in chars:
            name = f"{ord(ch):x}.mp3"
            raw = os.path.join(td, name + ".wav")
            run([sys.executable, "-m", "piper", "-m", model, "-f", raw,
                 "--length-scale", "1.2"], input=ch.encode(), capture_output=True)
            out = os.path.join(a.out_root, name)
            run(["ffmpeg", "-y", "-loglevel", "error", "-i", raw, "-af",
                 "adelay=100|100,apad=pad_dur=0.1,loudnorm=I=-16:TP=-1.5:LRA=7",
                 "-ar", "24000", "-ac", "1", "-b:a", "48k", out])
            dur = float(run(["ffprobe", "-v", "error", "-show_entries", "format=duration",
                             "-of", "csv=p=0", out], capture_output=True, text=True).stdout)
            size = os.path.getsize(out)
            total += size
            if dur > MAX_SEC:
                errors.append(f"{ch}: 时长 {dur:.2f}s 超过 {MAX_SEC}s")
            if size > MAX_BYTES:
                errors.append(f"{ch}: {size} 字节超过单文件上限")
            rows.append((ch, name, dur, size))
    if total > TOTAL_BYTES:
        errors.append(f"总大小 {total} 字节超过上限")
    if a.only:
        print("只补字模式，不改 SOURCES.md：" + "".join(c for c, *_ in rows))
        for ch, n, d, s in rows:
            print(f"{ch} {n} {d:.2f}s {s}B")
        if errors:
            print("\n".join(errors), file=sys.stderr); sys.exit(1)
        return
    with open(os.path.join(a.out_root, "SOURCES.md"), "w", encoding="utf-8") as f:
        f.write("# 生字单字读音来源（0026、0068）\n\n")
        f.write(f"工具：Piper TTS（MIT，离线），声线 {MODEL}；人工修改：无。\n\n")
        f.write(f"生成日期：{datetime.date.today().isoformat()}\n\n")
        f.write("| 字 | 文件 | 时长(s) | 大小(B) |\n|---|---|---|---|\n")
        for ch, n, d, s in rows:
            f.write(f"| {ch} | {n} | {d:.2f} | {s} |\n")
    if errors:
        print("生成校验失败：\n" + "\n".join(errors), file=sys.stderr)
        sys.exit(1)
    print(f"OK：{len(rows)} 个字，合计 {total} 字节")


if __name__ == "__main__":
    main()
