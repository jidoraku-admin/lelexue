#!/usr/bin/env python3
"""配音重生成 + 语音识别择优（决定 0068 的 Piper 声源不变：en_US-amy-medium）。

对 docs/data/english-audio-regen-targets.json 里的每条文本，用不同语速、噪声参数、结尾标点生成多个版本，
句尾补 0.2 秒空白，用两个不同来源的识别模型（Whisper base.en、Zipformer gigaspeech）都识别正确的才采用。
采用后同时重做慢速档（WSOLA 0.7，沿用 apps/english/tool/gen_slow_audio.py）。
没有版本通过的保持原文件不动，写进报告，交人工处理。
用法：regen_audio.py --model amy.onnx --asr-dir <含两个识别模型的目录> [--variants 12] [--limit N]
"""
import argparse, array, json, pathlib, re, subprocess, sys, wave, io, random
import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[2]
ASSETS = ROOT / "apps" / "english" / "assets" / "audio"
sys.path.insert(0, str(ROOT / "apps" / "english" / "tool"))

EQ = [{'colour','color'},{'colours','colors'},{'mum','mom'},{'ok','okay'},{'bye','by','buy'},{'two','to','too'},{'four','for'},{'sun','son'},{'see','sea','c'},{'eye','i','ay'},{'bee','be','b'},{'one','won'},{'sarah','sara'},{'hello','hullo'},{'goodbye','good-bye','good bye'},{"o'clock",'oclock'},{'no','know'},{"i'm",'im'},{'its',"it's"},{'knapp','nap'},{'yuan','ewen','ewan','un','ewin','yewen'}]
NUM = {'0':'zero','1':'one','2':'two','3':'three','4':'four','5':'five','6':'six','7':'seven','8':'eight','9':'nine','10':'ten'}


def canon(t):
    t = t.lower().replace('’', "'").replace('-', ' ')
    t = re.sub(r"\[.*?\]", "", t)
    t = re.sub(r"[^a-z0-9' ]", " ", t)
    ws = []
    for w in t.split():
        w = NUM.get(w, w)
        for s in EQ:
            if w in s:
                w = sorted(s)[0]
                break
        ws.append(w)
    out = []
    for w in ws:  # 去掉识别器的重复幻觉
        if out and out[-1] == w and len(ws) >= 4:
            continue
        out.append(w)
    return ' '.join(out)


class Asr:
    def __init__(self, d):
        import sherpa_onnx as s
        d = pathlib.Path(d)
        w = d / 'sherpa-onnx-whisper-base.en'
        g = d / 'sherpa-onnx-zipformer-gigaspeech-2023-12-12'
        self.w = s.OfflineRecognizer.from_whisper(encoder=str(w / 'base.en-encoder.int8.onnx'), decoder=str(w / 'base.en-decoder.int8.onnx'), tokens=str(w / 'base.en-tokens.txt'), language='en', task='transcribe', num_threads=4)
        self.z = s.OfflineRecognizer.from_transducer(encoder=str(g / 'encoder-epoch-30-avg-1.int8.onnx'), decoder=str(g / 'decoder-epoch-30-avg-1.int8.onnx'), joiner=str(g / 'joiner-epoch-30-avg-1.int8.onnx'), tokens=str(g / 'tokens.txt'), num_threads=4, decoding_method='greedy_search')

    def run(self, x16k):
        r = []
        for m in (self.w, self.z):
            st = m.create_stream()
            st.accept_waveform(16000, np.concatenate([x16k, np.zeros(8000, dtype=np.float32)]))
            m.decode_stream(st)
            r.append(st.result.text)
        return r


def to16k(pcm, sr):
    p = subprocess.run(['ffmpeg', '-v', 'quiet', '-f', 's16le', '-ar', str(sr), '-ac', '1', '-i', '-', '-f', 'f32le', '-ar', '16000', '-'], input=pcm.tobytes(), capture_output=True)
    return np.frombuffer(p.stdout, dtype=np.float32)


def synth(voice, text, ls, ns, nw, tail=0.2):
    from piper import SynthesisConfig
    buf = io.BytesIO()
    with wave.open(buf, 'wb') as w:
        voice.synthesize_wav(text, w, syn_config=SynthesisConfig(length_scale=ls, noise_scale=ns, noise_w_scale=nw))
    buf.seek(0)
    with wave.open(buf) as r:
        sr = r.getframerate()
        pcm = np.frombuffer(r.readframes(r.getnframes()), dtype=np.int16)
    pcm = np.concatenate([pcm, np.zeros(int(sr * tail), dtype=np.int16)])
    return sr, pcm


def variants(n, seed):
    rnd = random.Random(seed)
    base = [(1.0, 0.667, 0.8), (1.1, 0.5, 0.6), (0.95, 0.667, 0.8), (1.2, 0.4, 0.5), (1.05, 0.8, 0.9)]
    out = list(base)
    while len(out) < n:
        out.append((round(rnd.uniform(0.9, 1.3), 2), round(rnd.uniform(0.3, 0.9), 2), round(rnd.uniform(0.4, 1.0), 2)))
    return out[:n]


def forms(text):
    """同一文本的几种写法：结尾标点不同，读尾音的力度不同。"""
    t = text.rstrip('.!?,')
    return [text, t + '.', t + '!', t + ',']


def save(path, sr, pcm):
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr)
        w.writeframes(pcm.tobytes())


def carrier(a, voice, asr, targets):
    """孤立单词识别不稳：把词放进固定句式读出来，两个模型都在句里识别到这个词，
    说明声线读得出这个词，孤立识别失败多半是识别器对短词的偏差；句内也识别不到的才算真有问题。"""
    failed = {r['file'] for r in json.loads(pathlib.Path(a.carrier_for).read_text(encoding='utf-8')) if r['status'] == 'failed'}
    out = []
    for t in targets:
        if t['file'] not in failed:
            continue
        word = t['text'].rstrip('.!?,')
        want = canon(word)
        hits = total = 0
        for frame in ('Say {w}, please.', 'I can say {w}.', 'The word is {w}.'):
            for ls, ns, nw in variants(3, 7):
                total += 1
                sr, pcm = synth(voice, frame.format(w=word), ls, ns, nw, tail=0.0)
                ws, zs = asr.run(to16k(pcm, sr))
                if want in canon(ws) and want in canon(zs):
                    hits += 1
        out.append(dict(file=t['file'], text=t['text'], carrier_hits=hits, carrier_total=total,
                        verdict='句内两模型都识别到' if hits >= total // 2 else '句内也识别不到' if hits == 0 else '句内部分识别到'))
        print(out[-1], flush=True)
    pathlib.Path(a.report).write_text(json.dumps(out, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--model', required=True)
    ap.add_argument('--asr-dir', required=True)
    ap.add_argument('--targets', default=str(ROOT / 'docs/data/english-audio-regen-targets.json'))
    ap.add_argument('--report', default=str(ROOT / 'docs/data/english-audio-regen-report.json'))
    ap.add_argument('--variants', type=int, default=12)
    ap.add_argument('--limit', type=int, default=0)
    ap.add_argument('--carrier-for', default='', help='报告 json 路径：只对其中 failed 的条目做句内验证，不改音频')
    a = ap.parse_args()
    from piper import PiperVoice
    from gen_slow_audio import read, stretch
    voice = PiperVoice.load(a.model)
    asr = Asr(a.asr_dir)
    targets = json.loads(pathlib.Path(a.targets).read_text(encoding='utf-8'))
    # 新词（英语页新增、索引里还没有的词）：docs/data/english-audio-new-words.json，择优通过后补进 audio_index.json
    newf = ROOT / 'docs/data/english-audio-new-words.json'
    idx_path = ASSETS / 'audio_index.json'
    if newf.exists():
        idx0 = json.loads(idx_path.read_text(encoding='utf-8'))
        targets = targets + [t for t in json.loads(newf.read_text(encoding='utf-8'))
                             if t['text'] not in idx0]
        rp = pathlib.Path(a.report)
        if rp.exists():  # 已采用的旧条目不重做（再跑只做新词）
            done = {r['file'] for r in json.loads(rp.read_text(encoding='utf-8')) if r.get('status') == 'adopted'}
            targets = [t for t in targets if t.get('new') or t['file'] not in done]
    if a.limit:
        targets = targets[:a.limit]
    if a.carrier_for:
        carrier(a, voice, asr, targets)
        return
    report = []
    for t in targets:
        want = canon(t['text'])
        won = None
        tried = 0
        for ls, ns, nw in variants(a.variants, hash(t['file']) & 0xffff):
            for form in forms(t['text']):
                tried += 1
                sr, pcm = synth(voice, form, ls, ns, nw)
                ws, zs = asr.run(to16k(pcm, sr))
                if canon(ws) == want and canon(zs) == want:
                    won = (sr, pcm, form, ls, ns, nw, ws, zs)
                    break
            if won:
                break
        unverified = False
        if not won and t.get('new') and not t.get('manual'):
            # 页面新增的词，识别器认不出（生僻短词，如 vat、yum、zig）：用默认参数的一版先放进去，标「未核」，交真人听
            ls, ns, nw = 1.0, 0.667, 0.8
            form = t['text'].rstrip('.!?,') + '!'
            sr, pcm = synth(voice, form, ls, ns, nw)
            ws, zs = asr.run(to16k(pcm, sr))
            won = (sr, pcm, form, ls, ns, nw, ws, zs)
            unverified = True
        rec = dict(file=t['file'], text=t['text'], manual=t.get('manual', False), tried=tried)
        if won and not t.get('manual'):
            sr, pcm, form, ls, ns, nw, ws, zs = won
            save(ASSETS / t['file'], sr, pcm)
            idx = json.loads((ASSETS / 'audio_index.json').read_text(encoding='utf-8'))
            if t.get('new') and not unverified:  # 未核的词不接到按钮上，只留文件待核
                idx['slow|' + t['text']] = 'slow/' + t['file']
                idx[t['text']] = t['file']
                (ASSETS / 'audio_index.json').write_text(json.dumps(idx, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
            if not unverified and any(k.startswith('slow|') and v == 'slow/' + t['file'] for k, v in idx.items()):  # 只重做索引里登记过的慢速档
                sr2, x = read(str(ASSETS / t['file']))
                y = stretch(x, 0.7)
                save(ASSETS / 'slow' / t['file'], sr2, np.frombuffer(y.tobytes(), dtype=np.int16))
            rec.update(status='adopted_unverified' if unverified else 'adopted', form=form, length_scale=ls, noise_scale=ns, noise_w=nw, whisper=ws, zipformer=zs)
        else:
            rec.update(status='manual' if t.get('manual') else 'failed')
        report.append(rec)
        print(rec['status'], t['file'], tried, flush=True)
    rp = pathlib.Path(a.report)
    if rp.exists():  # 只做新词时保留以前的记录
        old = json.loads(rp.read_text(encoding='utf-8'))
        new_files = {r['file'] for r in report}
        report = [r for r in old if r['file'] not in new_files] + report
    pathlib.Path(a.report).write_text(json.dumps(report, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    from collections import Counter
    print(Counter(r['status'] for r in report))


if __name__ == '__main__':
    main()
