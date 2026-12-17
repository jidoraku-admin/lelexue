#!/usr/bin/env python3
"""按章 manifest 用 Piper（离线开源 TTS）生成剧情配音（CH-69-e 合并 gen_ch1/2/3/4_10_voice.py）。

依据：决定 0068（方案参照）、0026（AI 配音，上线前总监验收）、0082（换版本、换册只换数据）。
章清单默认取 --manifest-dir 下全部 chinese-story-ch<N>-voice-manifest.json，不写死章数；
版本与册由 --out-root 与 --manifest-dir 指定，脚本内不含课本内容。
玩家占位符处不读名字，留 GAP_SEC 停顿（名字由界面显示）。
校验（时长、大小、文件名与 manifest 一致）不通过则退出码 1。
用法：gen_story_voice.py --voices-dir <Piper 模型目录> [--chapters 1 2 ...]
        [--manifest-dir docs/data] [--out-root apps/chinese/assets/tongbian/g3a/voice]
输出：<out-root>/ch<N>/ch<N>-NN.mp3 与 SOURCES.md。
依赖：piper-tts、ffmpeg、ffprobe。只处理脚本化剧情文本，不含学生数据。
"""
import argparse
import datetime
import glob
import json
import os
import re
import subprocess
import sys
import tempfile

MODEL = "zh_CN-huayan-medium"
PLAYER = "{玩家}"
# 角色 -> length_scale（>1 更慢）；旁白略慢，便于学生跟读，其他角色台词用默认 1.0
ROLES = {"旁白": 1.1}
DEFAULT_SCALE = 1.0
GAP_SEC = 0.6
EDGE_MS = 150
MAX_SEC = 12.0
MAX_BYTES = 80 * 1024
TOTAL_BYTES = 2 * 1024 * 1024
MANIFEST_RE = re.compile(r"chinese-story-ch(\d+)-voice-manifest\.json$")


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


def list_chapters(manifest_dir):
    """章清单取自 manifest 目录数据。"""
    found = []
    for p in glob.glob(os.path.join(manifest_dir, "chinese-story-ch*-voice-manifest.json")):
        m = MANIFEST_RE.search(os.path.basename(p))
        if m:
            found.append(int(m.group(1)))
    return sorted(found)


def gen(voices_dir, manifest_dir, out_root, ch):
    path = os.path.join(manifest_dir, f"chinese-story-ch{ch}-voice-manifest.json")
    with open(path, encoding="utf-8") as f:
        m = json.load(f)
    out_dir = os.path.join(out_root, f"ch{ch}")
    os.makedirs(out_dir, exist_ok=True)
    model = os.path.join(voices_dir, MODEL + ".onnx")
    expected, errors, rows, total = set(), [], [], 0
    has_player = False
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
            has_player = has_player or PLAYER in ln["text"]
            render(model, ln["text"], scale, raw, td, ln["id"])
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
        if has_player:
            f.write("玩家占位符处留空停顿。\n\n")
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
    ap.add_argument("--manifest-dir", default="docs/data")
    ap.add_argument("--out-root", default="apps/chinese/assets/tongbian/g3a/voice")
    ap.add_argument("--chapters", type=int, nargs="*", default=None,
                    help="缺省取 manifest 目录里的全部章")
    a = ap.parse_args()
    chapters = a.chapters or list_chapters(a.manifest_dir)
    if not chapters:
        print("未找到任何章 manifest", file=sys.stderr)
        sys.exit(1)
    ok = [gen(a.voices_dir, a.manifest_dir, a.out_root, c) for c in chapters]
    sys.exit(0 if all(ok) else 1)


if __name__ == "__main__":
    main()
