#!/usr/bin/env python3
"""PEP 三上音频（EN-T-267，决定 0068、0082）。

收集 apps/english/assets/data/pep 下的词、具体句型、选择题英文选项，
写出清单 docs/data/english-pep-g3a-audio-manifest.json；
带 --model 时再用 Piper 生成正常速与慢速两档 wav，并登记 audio_index.json
（正常档键为文本，慢速档键为 "slow|文本"）。只用开源离线 Piper，不涉及学生数据。

用法：
  python3 scripts/english/gen_pep_audio.py                      # 只写清单（纯标准库）
  python3 scripts/english/gen_pep_audio.py --model X.onnx       # 清单 + 生成音频
"""
import argparse
import json
import pathlib
import re
import sys
import wave

ROOT = pathlib.Path(__file__).resolve().parents[2]
ASSETS = ROOT / "apps" / "english" / "assets"
MANIFEST = ROOT / "docs" / "data" / "english-pep-g3a-audio-manifest.json"
sys.path.insert(0, str(ROOT / "apps" / "english" / "tool"))


def slug(text: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def is_english(text: str) -> bool:
    return (
        bool(re.search(r"[A-Za-z]", text))
        and re.fullmatch(r"[\x20-\x7e’]+", text) is not None
        and "___" not in text
    )


def collect() -> dict:
    words, sentences = set(), set()
    for path in sorted((ASSETS / "data" / "pep").glob("unit[0-9].json")):
        unit = json.loads(path.read_text(encoding="utf-8"))
        words.update(w["en"].strip() for w in unit["words"] if is_english(w["en"].strip()))
        for s in unit["sentences"]:
            sentences.update(p.strip() for p in s.split(" / ") if is_english(p.strip()))
    for path in sorted((ASSETS / "data" / "pep" / "question_bank").glob("*.json")):
        data = json.loads(path.read_text(encoding="utf-8"))
        data = data if isinstance(data, list) else data.get("questions", [])
        for q in data:
            for o in q.get("options", []):
                t = o.get("text", "").strip() if isinstance(o, dict) else str(o).strip()
                if is_english(t):
                    sentences.add(t)
    extra = ASSETS / "data" / "pep" / "audio_extra.json"
    if extra.exists():
        for t in json.loads(extra.read_text(encoding="utf-8")).get("sentences", []):
            if is_english(t.strip()):
                sentences.add(t.strip())
    return {"words": sorted(words), "sentences": sorted(sentences - words)}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model")
    ap.add_argument("--rate", type=float, default=0.7)
    args = ap.parse_args()
    items = collect()
    head = {"edition": "pep", "volume": "g3a", "engine": "Piper（决定 0068）"}

    def save(generated: bool):
        body = {**head, "generated": generated, **items}
        MANIFEST.write_text(json.dumps(body, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    prev = json.loads(MANIFEST.read_text(encoding="utf-8")) if MANIFEST.exists() else {}
    save(bool(prev.get("generated")) and not args.model and all(prev.get(k) == v for k, v in items.items()))
    texts = items["words"] + items["sentences"]
    print(f"清单：{len(items['words'])} 词，{len(items['sentences'])} 句")
    if not args.model:
        return
    from piper import PiperVoice
    from gen_slow_audio import read, stretch

    voice = PiperVoice.load(args.model)
    audio = ASSETS / "audio"
    (audio / "slow").mkdir(parents=True, exist_ok=True)
    idx_path = audio / "audio_index.json"
    index = json.loads(idx_path.read_text(encoding="utf-8"))
    made = 0
    for text in texts:
        name = slug(text) + ".wav"
        if text in index and (audio / name).exists() and ("slow|" + text) in index:
            continue  # 已有正常与慢速音频的不重录，新增句子才生成
        made += 1
        with wave.open(str(audio / name), "wb") as w:
            voice.synthesize_wav(text, w)
        sr, x = read(str(audio / name))
        y = stretch(x, args.rate)
        with wave.open(str(audio / "slow" / name), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(sr)
            w.writeframes(y.tobytes())
        index[text] = name
        index["slow|" + text] = "slow/" + name
    idx_path.write_text(json.dumps(dict(sorted(index.items())), ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    save(True)
    print(f"生成 {made} 条（正常与慢速），清单共 {len(texts)} 条")


if __name__ == "__main__":
    main()
