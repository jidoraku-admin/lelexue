#!/usr/bin/env python3
"""补齐英语页「点了会读」的文本在 audio_index.json 里缺的语音（Piper amy-medium，与 gen_audio.py 同声线）。

来源：learn/pep/letters.json（例词、拼读小词、听音题词）、reading_time.json（句子）、
appendix.json（歌曲/歌谣/表达法/字母表/复习里的词句，含 ___ 或 … 的句型模板不读）。
用法：fill_audio.py --list            只列出缺口，缺口为空时退出码 0，否则 1
      fill_audio.py --model <onnx>    生成缺口语音并写入索引
"""
import argparse, json, pathlib, re, sys, wave

ROOT = pathlib.Path(__file__).resolve().parents[2]
ASSETS = ROOT / "apps" / "english" / "assets"
sys.path.insert(0, str(pathlib.Path(__file__).parent))


def slug(text):
    import unicodedata
    text = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def speakable(t):
    """与 apps/english/lib/data/speech_player.dart 的 speakableText 同规则。"""
    i = t.find("___")
    if i >= 0:
        return re.sub(r"[,，\s]+$", "", t[:i].strip())
    if " / " in t:
        t = " ".join(x.strip() for x in t.split(" / "))
    return t


def _ok(t):
    return (isinstance(t, str) and re.search(r"[A-Za-z]", t)
            and not re.search(r"[\u4e00-\u9fff]", t) and "___" not in t and "…" not in t
            and len(t) > 1)


def spoken():
    out = set()
    L = json.loads((ASSETS / "learn/pep/letters.json").read_text(encoding="utf-8"))
    for p in L["pages"]:
        for l in p["letters"]:
            out.update(l["words"])
        out.update(p.get("readWords", []))
        for q in p.get("listenFirstSound", []):
            out.add(q["word"])
    R = json.loads((ASSETS / "learn/pep/reading_time.json").read_text(encoding="utf-8"))
    for p in R.get("passages", R.get("pages", [])):
        out.update(p.get("sentences", []))
    A = json.loads((ASSETS / "learn/pep/appendix.json").read_text(encoding="utf-8"))
    for s in A["appendix1"]:
        out.update(s["points"])
    for c in A["appendix2"]:
        out.update(c.get("exampleWords", []))
    for e in A["appendix5"]:
        out.add(e["pattern"])
    for l in A["appendix6"]:
        out.add(l["exampleWord"])
    for r in A["revision"]:
        out.update(r["points"])
    U = json.loads((ASSETS / "data/pep/unit_sentences.json").read_text(encoding="utf-8"))
    for v in U["units"].values():
        out.update(speakable(x) for x in v)
    out = {speakable(t) for t in out}  # 句型模板按读法取（含 ___ 的只读前半）
    return sorted(t for t in out if _ok(t))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--model")
    a = ap.parse_args()
    idx_path = ASSETS / "audio" / "audio_index.json"
    idx = json.loads(idx_path.read_text(encoding="utf-8"))
    texts = spoken()
    # 重点句型页每条都有「慢读」：慢速档也要齐
    slow_src = set(speakable(x) for v in json.loads((ASSETS / "data/pep/unit_sentences.json").read_text(encoding="utf-8"))["units"].values() for x in v)
    miss = [t for t in texts if t not in idx]
    miss_slow = [t for t in sorted(slow_src) if _ok(t) and "slow|" + t not in idx]
    if a.list or not a.model:
        print("\n".join(miss + ["slow|" + t for t in miss_slow]) or "无缺口")
        sys.exit(1 if (miss or miss_slow) else 0)
    from piper import PiperVoice
    voice = PiperVoice.load(a.model)
    for t in miss:
        name = slug(t) + ".wav"
        with wave.open(str(ASSETS / "audio" / name), "wb") as w:
            voice.synthesize_wav(t, w)
        idx[t] = name
    sys.path.insert(0, str(ROOT / "apps" / "english" / "tool"))
    import gen_slow_audio as gs
    (ASSETS / "audio" / "slow").mkdir(exist_ok=True)
    for t in miss_slow:
        if t not in idx:  # 慢速档由正常档拉伸得到，正常档要先有
            name = slug(t) + ".wav"
            with wave.open(str(ASSETS / "audio" / name), "wb") as w:
                voice.synthesize_wav(t, w)
            idx[t] = name
        rate, x = gs.read(str(ASSETS / "audio" / idx[t]))
        y = gs.stretch(x, 0.7)
        with wave.open(str(ASSETS / "audio" / "slow" / (slug(t) + ".wav")), "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(rate)
            w.writeframes(y.tobytes())
        idx["slow|" + t] = "slow/" + slug(t) + ".wav"
    idx_path.write_text(json.dumps(idx, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"补 {len(miss)} 条正常、{len(miss_slow)} 条慢速")


if __name__ == "__main__":
    main()
