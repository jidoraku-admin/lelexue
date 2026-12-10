#!/usr/bin/env python3
"""按 docs/data/english-u1-voice-manifest.json 用 Piper（离线开源 TTS）生成 U1 配音。

依据：决定 0068、docs/product/english-u1-voiceover.md。
用法：gen_u1_voice.py --voices-dir <已下载的 Piper 模型目录> --out apps/english/assets/voice/u1
依赖：piper-tts（pip）、ffmpeg、ffprobe。只处理脚本化台词，不含学生数据。
"""
import argparse
import datetime
import json
import os
import re
import subprocess
import sys
import tempfile

# 声线映射（规范第 2 节）；length_scale = extra / 语速
VOICES = {
    "xiaoli": {"model": "en_US-amy-medium", "extra": 1.0, "desc": "明亮亲切（女声，近似童声）"},
    "ayuan": {"model": "en_US-ryan-medium", "extra": 1.0, "desc": "中性均匀（Piper 无机械声线，机械质感由审核泳道判定）"},
    "tuantuan": {"model": "en_US-kristin-medium", "extra": 1.12, "desc": "温和稍慢（语速再慢约 10%）"},
}
CHORUS = ["xiaoli", "ayuan", "tuantuan"]
CHORUS_OFFSET_MS = 100
EDGE_MS = 150
GAP_4_5_MS = 600
MAX_SLOT_RATIO = 0.7
SR = "22050"
MP3_BITRATE = "48k"  # 规范 64 kbps 以内；48k 保证 12 秒镜头内单文件 < 60 KB


def run(cmd, **kw):
    return subprocess.run(cmd, check=True, **kw)


def duration(path):
    out = run(["ffprobe", "-v", "error", "-show_entries", "format=duration",
               "-of", "csv=p=0", path], capture_output=True, text=True).stdout
    return float(out.strip())


def tts(text, speaker, rate, voices_dir, out_wav):
    v = VOICES[speaker]
    scale = v["extra"] / rate
    model = os.path.join(voices_dir, v["model"] + ".onnx")
    run([sys.executable, "-m", "piper", "-m", model, "-f", out_wav,
         "--length-scale", f"{scale:.3f}"], input=text.encode(), capture_output=True)


def silence(ms, out_wav):
    run(["ffmpeg", "-y", "-loglevel", "error", "-f", "lavfi", "-i",
         f"anullsrc=r={SR}:cl=mono", "-t", f"{ms / 1000:.3f}", out_wav])


def concat(parts, out_wav):
    """统一为 22050 Hz 单声道 wav 后拼接。"""
    with tempfile.TemporaryDirectory() as td:
        norm = []
        for i, p in enumerate(parts):
            q = os.path.join(td, f"n{i}.wav")
            run(["ffmpeg", "-y", "-loglevel", "error", "-i", p, "-ar", SR, "-ac", "1", q])
            norm.append(q)
        lst = os.path.join(td, "l.txt")
        with open(lst, "w") as f:
            f.writelines(f"file '{q}'\n" for q in norm)
        run(["ffmpeg", "-y", "-loglevel", "error", "-f", "concat", "-safe", "0",
             "-i", lst, "-c", "copy", out_wav])


def build_line(line, d, voices_dir, td):
    shot, text, spk = line["shot"], line["text"], line["speaker"]
    words = len(re.findall(r"[A-Za-z']+", text))
    rate = 0.75 if words <= 1 else line.get("rate", d["rate"])  # 规范：单词句 0.75 倍；manifest 行可覆盖语速
    if shot == "4-5":  # 逐句慢读，句间停 600 ms，不重复
        segs = [s.strip() for s in re.split(r"[,.]", text) if s.strip()]
        gap6 = os.path.join(td, "gap600.wav")
        silence(GAP_4_5_MS, gap6)
        parts = []
        for i, s in enumerate(segs):
            w = os.path.join(td, f"{shot}-s{i}.wav")
            tts(s + ".", spk, rate, voices_dir, w)
            parts += ([gap6] if i else []) + [w]
        body = os.path.join(td, f"{shot}-body.wav")
        concat(parts, body)
        return body
    one = os.path.join(td, f"{shot}-one.wav")
    if spk == "all":  # 三位角色同时，错开 100 ms 起音
        tracks = []
        for i, c in enumerate(CHORUS):
            w = os.path.join(td, f"{shot}-{c}.wav")
            tts(text, c, rate, voices_dir, w)
            tracks.append((w, i * CHORUS_OFFSET_MS))
        cmd = ["ffmpeg", "-y", "-loglevel", "error"]
        for w, _ in tracks:
            cmd += ["-i", w]
        flt = "".join(f"[{i}]adelay={o}|{o}[a{i}];" for i, (_, o) in enumerate(tracks))
        flt += "".join(f"[a{i}]" for i in range(len(tracks)))
        flt += f"amix=inputs={len(tracks)}:normalize=0[o]"
        run(cmd + ["-filter_complex", flt, "-map", "[o]", "-ar", SR, "-ac", "1", one])
    else:
        tts(text, spk, rate, voices_dir, one)
    if not line.get("core"):
        return one
    gap = os.path.join(td, f"{shot}-gap.wav")
    silence(d["gap_ms"], gap)
    parts = []
    for i in range(d["repeat_core_sentence"]):
        parts += ([gap] if i else []) + [one]
    body = os.path.join(td, f"{shot}-body.wav")
    concat(parts, body)
    return body


def finalize(body, out_mp3, td, shot, d):
    edge = os.path.join(td, "edge.wav")
    silence(EDGE_MS, edge)
    padded = os.path.join(td, f"{shot}-padded.wav")
    concat([edge, body, edge], padded)
    # 短音频上 loudnorm 单遍不准：先 loudnorm，再按实测响度做增益修正（最多 4 轮），限幅约 -1 dBFS
    gain = 0.0
    for _ in range(4):
        af = f"loudnorm=I={d['lufs']}:TP=-1.5:LRA=7"
        if gain:
            af += f",volume={gain:.2f}dB,alimiter=limit=0.89:level=disabled"
        run(["ffmpeg", "-y", "-loglevel", "error", "-i", padded, "-af", af,
             "-ar", str(d["sample_rate"]), "-ac", "1", "-b:a", MP3_BITRATE, out_mp3])
        lufs = loudness(out_mp3)
        if lufs is None or abs(lufs - d["lufs"]) <= 0.5:
            break
        gain += d["lufs"] - lufs


def loudness(path):
    r = subprocess.run(["ffmpeg", "-nostats", "-i", path, "-af", "ebur128=peak=true",
                        "-f", "null", "-"], capture_output=True, text=True).stderr
    mm = re.findall(r"I:\s+(-?[\d.]+) LUFS", r)
    return float(mm[-1]) if mm else None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--manifest", default="docs/data/english-u1-voice-manifest.json")
    ap.add_argument("--voices-dir", required=True)
    ap.add_argument("--out", default="apps/english/assets/voice/u1")
    a = ap.parse_args()
    with open(a.manifest, encoding="utf-8") as f:
        m = json.load(f)
    d = m["defaults"]
    os.makedirs(a.out, exist_ok=True)
    expected, errors, rows, total = set(), [], [], 0
    with tempfile.TemporaryDirectory() as td:
        for line in m["lines"]:
            if line.get("dynamic_player_name"):
                continue  # 玩家名不预生成音频
            shot = line["shot"]
            name = f"{shot}.mp3"
            expected.add(name)
            out = os.path.join(a.out, name)
            finalize(build_line(line, d, a.voices_dir, td), out, td, shot, d)
            dur, size = duration(out), os.path.getsize(out)
            total += size
            if dur > line["slot_s"] * MAX_SLOT_RATIO:
                errors.append(f"{name}: 时长 {dur:.2f}s 超过镜头 {line['slot_s']}s 的 70%")
            if size > 60 * 1024:
                errors.append(f"{name}: {size} 字节超过单文件 60 KB 目标")
            lufs = loudness(out)
            if lufs is not None and abs(lufs - d["lufs"]) > 2.0:
                errors.append(f"{name}: 综合响度 {lufs} LUFS，偏离 {d['lufs']} 超过 2 LU")
            model = VOICES[line["speaker"]]["model"] if line["speaker"] in VOICES else "chorus(3)"
            rows.append((shot, line["speaker"], model, dur, size))
    actual = {f for f in os.listdir(a.out) if f.endswith(".mp3")}
    if actual != expected:
        errors.append(f"文件名与 manifest 不一致：多 {sorted(actual - expected)} 缺 {sorted(expected - actual)}")
    if total > 1.2 * 1024 * 1024:
        errors.append(f"总大小 {total} 字节超过 1.2 MB")
    with open(os.path.join(a.out, "SOURCES.md"), "w", encoding="utf-8") as f:
        f.write("# U1 配音来源（决定 0068）\n\n")
        f.write("工具：Piper TTS（MIT，离线，GitHub Actions 生成）；人工修改：无。\n\n")
        f.write(f"生成日期：{datetime.date.today().isoformat()}\n\n")
        f.write("| 镜号 | 角色 | 声线模型 | 时长(s) | 大小(B) |\n|---|---|---|---|---|\n")
        for shot, spk, model, dur, size in rows:
            f.write(f"| {shot} | {spk} | {model} | {dur:.2f} | {size} |\n")
        f.write("\n声线说明：" + "；".join(
            f"{k}={v['model']}（{v['desc']}）" for k, v in VOICES.items()) + "\n")
    if errors:
        print("生成校验失败：\n" + "\n".join(errors), file=sys.stderr)
        sys.exit(1)
    print(f"OK：{len(rows)} 个文件，合计 {total} 字节")


if __name__ == "__main__":
    main()
