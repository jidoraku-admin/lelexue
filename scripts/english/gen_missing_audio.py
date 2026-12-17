#!/usr/bin/env python3
"""补齐听选题缺的音频（EN-T-276，决定 0068）：扫描题库 listen_choose 的 stem.audio，
对 audio_index.json 里没有的句子用 Piper 生成 wav 并写入索引。需要装有 piper-tts 与声线模型的环境。
用法：python3 scripts/english/gen_missing_audio.py --model <en_US-amy-medium.onnx>
"""
import argparse
import json
import pathlib
import wave

from gen_audio import ASSETS, slug

from piper import PiperVoice


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", required=True)
    args = ap.parse_args()
    idx_path = ASSETS / "audio" / "audio_index.json"
    index = json.loads(idx_path.read_text(encoding="utf-8"))
    voice = PiperVoice.load(args.model)
    made = 0
    for f in sorted((ASSETS / "data" / "question_bank").glob("*.json")):
        data = json.loads(f.read_text(encoding="utf-8"))
        data = data if isinstance(data, list) else data.get("questions", [])
        for q in data:
            text = q.get("stem", {}).get("audio") if q.get("itemType") == "listen_choose" else None
            if not text or text in index:
                continue
            name = slug(text) + ".wav"
            with wave.open(str(ASSETS / "audio" / name), "wb") as wav:
                voice.synthesize_wav(text, wav)
            index[text] = name
            made += 1
    idx_path.write_text(json.dumps(dict(sorted(index.items())), ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"补齐 {made} 条语音")


if __name__ == "__main__":
    main()
