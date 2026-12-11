#!/usr/bin/env python3
"""按知识点动画配音 manifest 用 Piper 生成配音（决定 0068，EN-T-036 起通用于 7.x 各动画）。

manifest 例：docs/data/english-u1-concept-anim-001-voice.json（lines[].repeat / gap_ms / slot_s / file）。
用法：
  gen_concept_voice.py --manifest <json> --check                       # 只校验 manifest，不需要 Piper/ffmpeg
  gen_concept_voice.py --manifest <json> --voices-dir voices --out apps/english/assets/voice/concept/001
声线、响度、拼接复用 gen_u1_voice.py。只处理脚本化台词，不含学生数据。
"""
import argparse
import datetime
import json
import os
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

SPEAKERS = {"xiaoli", "ayuan", "tuantuan", "all"}


def _norm(t):
    """字幕用「 / 」分隔并列句时，与配音连读文本等价。"""
    return " ".join(str(t).replace(" / ", " ").split()) if t is not None else None


def validate(m):
    """返回错误列表：字段齐全、文件名唯一、角色合法、字幕与配音对应。"""
    errs = []
    d = m.get("defaults", {})
    for k in ("rate", "gap_ms", "sample_rate", "lufs", "max_ratio_of_slot"):
        if k not in d:
            errs.append(f"defaults 缺 {k}")
    files = set()
    for ln in m.get("lines", []):
        for k in ("shot", "speaker", "text", "slot_s", "file"):
            if k not in ln:
                errs.append(f"行 {ln.get('shot')} 缺 {k}")
        if ln.get("speaker") not in SPEAKERS:
            errs.append(f"{ln.get('shot')}: 未知角色 {ln.get('speaker')}")
        if ln.get("file") in files:
            errs.append(f"文件名重复 {ln.get('file')}")
        files.add(ln.get("file"))
        if not str(ln.get("file", "")).endswith(".mp3"):
            errs.append(f"{ln.get('shot')}: 文件须为 .mp3")
    subs = {s["shot"]: s for s in m.get("subtitles", [])}
    for ln in m.get("lines", []):
        s = subs.get(ln.get("shot"))
        if not s:
            errs.append(f"{ln.get('shot')}: 无对应字幕")
        elif _norm(s.get("en")) != _norm(ln.get("text")):
            errs.append(f"{ln.get('shot')}: 字幕与配音文本不一致")
    return errs


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--manifest", required=True)
    ap.add_argument("--voices-dir")
    ap.add_argument("--out")
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    with open(a.manifest, encoding="utf-8") as f:
        m = json.load(f)
    errors = validate(m)
    if a.check or errors:
        if errors:
            print("manifest 校验失败：\n" + "\n".join(errors), file=sys.stderr)
            sys.exit(1)
        print(f"OK：manifest 校验通过，{len(m['lines'])} 行")
        return
    if not a.voices_dir or not a.out:
        ap.error("生成需要 --voices-dir 与 --out")

    import gen_u1_voice as g  # 延迟导入：--check 不依赖 ffmpeg/piper

    d = m["defaults"]
    ratio = d["max_ratio_of_slot"]
    os.makedirs(a.out, exist_ok=True)
    expected, errors, rows, total = set(), [], [], 0
    with tempfile.TemporaryDirectory() as td:
        for ln in m["lines"]:
            shot = ln["shot"]
            expected.add(ln["file"])
            dd = {
                "rate": d["rate"],
                "gap_ms": ln.get("gap_ms", d["gap_ms"]),
                "repeat_core_sentence": ln.get("repeat", 1),
                "lufs": d["lufs"],
                "sample_rate": d["sample_rate"],
            }
            line = {"shot": shot, "speaker": ln["speaker"], "text": ln["text"],
                    "core": ln.get("repeat", 1) > 1, "rate": ln.get("rate", d["rate"])}
            out = os.path.join(a.out, ln["file"])
            g.finalize(g.build_line(line, dd, a.voices_dir, td), out, td, shot, dd)
            dur, size = g.duration(out), os.path.getsize(out)
            total += size
            if dur > ln["slot_s"] * ratio:
                errors.append(f"{ln['file']}: 时长 {dur:.2f}s 超过镜头 {ln['slot_s']}s 的 {int(ratio * 100)}%")
            if size > 60 * 1024:
                errors.append(f"{ln['file']}: {size} 字节超过单文件 60 KB 目标")
            lufs = g.loudness(out)
            if lufs is not None and abs(lufs - d["lufs"]) > 2.0:
                errors.append(f"{ln['file']}: 综合响度 {lufs} LUFS，偏离 {d['lufs']} 超过 2 LU")
            model = g.VOICES[ln["speaker"]]["model"] if ln["speaker"] in g.VOICES else "chorus(3)"
            rows.append((ln["file"], ln["speaker"], model, dur, size))
    actual = {f for f in os.listdir(a.out) if f.endswith(".mp3")}
    if actual != expected:
        errors.append(f"文件名与 manifest 不一致：多 {sorted(actual - expected)} 缺 {sorted(expected - actual)}")
    with open(os.path.join(a.out, "SOURCES.md"), "w", encoding="utf-8") as f:
        f.write(f"# {m.get('animation')} 配音来源（决定 0068）\n\n")
        f.write("工具：Piper TTS（MIT，离线，GitHub Actions 生成）；人工修改：无。\n\n")
        f.write(f"依据：{m.get('source')}（{m.get('wbs')}）；生成日期：{datetime.date.today().isoformat()}\n\n")
        f.write("| 文件 | 角色 | 声线模型 | 时长(s) | 大小(B) |\n|---|---|---|---|---|\n")
        for fn, spk, model, dur, size in rows:
            f.write(f"| {fn} | {spk} | {model} | {dur:.2f} | {size} |\n")
    if errors:
        print("生成校验失败：\n" + "\n".join(errors), file=sys.stderr)
        sys.exit(1)
    print(f"OK：{len(rows)} 个文件，合计 {total} 字节")


if __name__ == "__main__":
    main()
