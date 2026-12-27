#!/usr/bin/env python3
"""私有 AI 库素材生产工具（WBS S-59-b，docs/architecture/shared/private-ai-assets.md 第 4 节）。

只用标准库；拼片调用 ffmpeg。子命令：
  draft / image / speech / music / video  --manifest 清单.json --out-dir 目录
  compose  --storyboard 分镜.json --out 成片.mp4
  film     --subject 科目 --pdf 教材.pdf --pages 页码表.json --out-dir 目录 [--film 编号] [--source 教材文本...]
  check    --candidate 待查文本 --source 原稿... [--allow 术语表] [--max-run 8]

清单：{"items":[{"id":"u1-s1","prompt":"...","out":"u1-s1.mp3", ...可选参数}]}
  已存在的输出文件跳过；遇 429/503 按 30、60、120 秒退避，仍失败则留到下次。
配置来自环境变量 AI_COMPAT_BASE_URL、AI_COMPAT_API_KEY、AI_COMPAT_TEXT_MODEL
（可选 AI_COMPAT_IMAGE_MODEL、_SPEECH_MODEL、_MUSIC_MODEL、_VIDEO_MODEL）。
密钥只从环境变量读取，不接受命令行参数，不写日志。原稿路径只由参数传入。
"""
import argparse
import base64
import json
import os
import subprocess
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

BACKOFF = (30, 60, 120)
BUSY = (429, 503)
POLL_SECONDS = 10
POLL_LIMIT = 90


class Busy(Exception):
    """忙时退避后仍失败，留到下次。"""


class Config:
    def __init__(self, env=None):
        env = os.environ if env is None else env
        self.base = env.get("AI_COMPAT_BASE_URL", "").rstrip("/")
        self.key = env.get("AI_COMPAT_API_KEY", "")
        self.models = {
            "text": env.get("AI_COMPAT_TEXT_MODEL", ""),
            "image": env.get("AI_COMPAT_IMAGE_MODEL", ""),
            "speech": env.get("AI_COMPAT_SPEECH_MODEL", ""),
            "music": env.get("AI_COMPAT_MUSIC_MODEL", ""),
            "video": env.get("AI_COMPAT_VIDEO_MODEL", ""),
        }

    def validate(self):
        if not self.base or not self.key:
            raise SystemExit("缺少环境变量 AI_COMPAT_BASE_URL 或 AI_COMPAT_API_KEY")


def request(cfg, method, path, payload=None, sleep=time.sleep, opener=urllib.request.urlopen):
    """发请求，返回 (content_type, bytes)。429/503 退避重试。错误信息不含密钥与请求体。"""
    data = json.dumps(payload).encode() if payload is not None else None
    for wait in (*BACKOFF, None):
        req = urllib.request.Request(cfg.base + path, data=data, method=method)
        req.add_header("Authorization", "Bearer " + cfg.key)
        if data is not None:
            req.add_header("Content-Type", "application/json")
        try:
            with opener(req, timeout=300) as r:
                return r.headers.get("Content-Type", ""), r.read()
        except urllib.error.HTTPError as e:
            if e.code not in BUSY:
                raise RuntimeError(f"{method} {path} 失败：HTTP {e.code}") from None
            if wait is None:
                raise Busy(f"{path} 仍忙（HTTP {e.code}），留到下次") from None
            sleep(wait)
    raise Busy(path)


def request_json(cfg, method, path, payload=None, **kw):
    return json.loads(request(cfg, method, path, payload, **kw)[1])


def fetch_url(cfg, url, **kw):
    """下载结果文件；同源才带密钥。"""
    if url.startswith(cfg.base):
        return request(cfg, "GET", url[len(cfg.base):], **kw)[1]
    with urllib.request.urlopen(url, timeout=300) as r:
        return r.read()


def as_bytes(cfg, ctype, body, **kw):
    """响应可能是二进制，或含 b64_json / audio / url 的 JSON。"""
    if "json" not in ctype:
        return body
    obj = json.loads(body)
    item = (obj.get("data") or [obj])[0]
    if item.get("b64_json"):
        return base64.b64decode(item["b64_json"])
    if item.get("audio"):
        return base64.b64decode(item["audio"])
    if item.get("url"):
        return fetch_url(cfg, item["url"], **kw)
    raise RuntimeError("响应里没有可用的结果")


def gen_draft(cfg, item, **kw):
    body = {"model": cfg.models["text"], "messages": [{"role": "user", "content": item["prompt"]}]}
    obj = request_json(cfg, "POST", "/v1/chat/completions", body, **kw)
    return obj["choices"][0]["message"]["content"].encode()


def gen_image(cfg, item, **kw):
    body = {"model": cfg.models["image"], "prompt": item["prompt"], "n": 1,
            "size": item.get("size", "1024x1024")}
    ctype, raw = request(cfg, "POST", "/v1/images/generations", body, **kw)
    return as_bytes(cfg, ctype, raw, **kw)


def gen_speech(cfg, item, **kw):
    body = {"model": cfg.models["speech"], "input": item["prompt"]}
    if item.get("voice"):
        body["voice"] = item["voice"]
    ctype, raw = request(cfg, "POST", "/v1/audio/speech", body, **kw)
    return as_bytes(cfg, ctype, raw, **kw)


def gen_music(cfg, item, **kw):
    body = {"model": cfg.models["music"], "prompt": item["prompt"]}
    if item.get("duration"):
        body["duration"] = item["duration"]
    ctype, raw = request(cfg, "POST", "/v1/audio/music", body, **kw)
    return as_bytes(cfg, ctype, raw, **kw)


def gen_video(cfg, item, sleep=time.sleep, **kw):
    """提交镜头（2 至 5 秒，可给首帧图片），轮询 /v1/tasks/{id}。"""
    body = {"model": cfg.models["video"], "prompt": item["prompt"],
            "duration": min(max(int(item.get("duration", 5)), 2), 5)}
    if item.get("first_frame"):
        body["image"] = base64.b64encode(Path(item["first_frame"]).read_bytes()).decode()
    task = request_json(cfg, "POST", "/v1/videos", body, sleep=sleep, **kw)
    tid = task.get("id") or task.get("task_id")
    for _ in range(POLL_LIMIT):
        st = request_json(cfg, "GET", f"/v1/tasks/{tid}", sleep=sleep, **kw)
        status = st.get("status")
        if status in ("succeeded", "completed", "done"):
            url = st.get("url") or (st.get("result") or {}).get("url") \
                or ((st.get("data") or [{}])[0].get("url"))
            if not url:
                raise RuntimeError("任务完成但没有结果地址")
            return fetch_url(cfg, url, sleep=sleep, **kw)
        if status in ("failed", "error", "cancelled"):
            raise RuntimeError(f"镜头任务失败：{status}")
        sleep(POLL_SECONDS)
    raise Busy("镜头任务超时，留到下次")


GENERATORS = {"draft": gen_draft, "image": gen_image, "speech": gen_speech,
              "music": gen_music, "video": gen_video}


def run_manifest(cfg, kind, manifest, out_dir, **kw):
    """逐项生产；已有输出跳过；忙则停在当前项。返回 (完成, 跳过, 留待下次, 失败)。"""
    items = json.loads(Path(manifest).read_text(encoding="utf-8"))["items"]
    out_dir = Path(out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    done, skipped, pending, failed = [], [], [], []
    for i, item in enumerate(items):
        out = out_dir / item["out"]
        if out.is_file() and out.stat().st_size > 0:
            skipped.append(item["id"])
            continue
        try:
            data = GENERATORS[kind](cfg, item, **kw)
        except Busy:
            pending = [x["id"] for x in items[i:] if not (out_dir / x["out"]).is_file()]
            break
        except Exception as e:  # 单项失败不拖垮整批
            failed.append((item["id"], str(e)))
            continue
        out.parent.mkdir(parents=True, exist_ok=True)
        tmp = out.with_name(out.name + ".part")
        tmp.write_bytes(data)
        tmp.replace(out)
        done.append(item["id"])
    return done, skipped, pending, failed


# ---------- compose ----------

def srt_time(sec):
    ms = round(sec * 1000)
    return f"{ms // 3600000:02d}:{ms // 60000 % 60:02d}:{ms // 1000 % 60:02d},{ms % 1000:03d}"


def build_srt(shots):
    lines, t = [], 0.0
    for n, s in enumerate(shots, 1):
        d = float(s["duration"])
        if s.get("subtitle"):
            lines += [str(n), f"{srt_time(t)} --> {srt_time(t + d)}", s["subtitle"], ""]
        t += d
    return "\n".join(lines)


def compose_commands(sb, base_dir, out, srt_path):
    """返回 ffmpeg 命令列表：逐镜头裁定时长，再拼接，叠字幕，混入配音与音乐。"""
    base = Path(base_dir)
    out = Path(out)
    cmds, parts = [], []
    for i, s in enumerate(sb["shots"]):
        part = out.with_name(f"{out.stem}_shot{i}.mp4")
        parts.append(part)
        cmds.append(["ffmpeg", "-y", "-i", str(base / s["video"]), "-t", str(s["duration"]),
                     "-an", "-vf", "scale=trunc(iw/2)*2:trunc(ih/2)*2", str(part)])
    listing = out.with_name(out.stem + "_list.txt")
    listing.write_text("".join(f"file '{p.resolve()}'\n" for p in parts), encoding="utf-8")
    joined = out.with_name(out.stem + "_joined.mp4")
    cmds.append(["ffmpeg", "-y", "-f", "concat", "-safe", "0", "-i", str(listing),
                 "-c", "copy", str(joined)])
    final = ["ffmpeg", "-y", "-i", str(joined)]
    audio = [s for s in (sb.get("narration"), sb.get("music")) if s]
    for a in audio:
        final += ["-i", str(base / a)]
    final += ["-vf", f"subtitles={srt_path}"]
    if len(audio) == 2:
        final += ["-filter_complex", "[1:a]volume=1.0[v];[2:a]volume=0.2[m];"
                  "[v][m]amix=inputs=2:duration=first[a]", "-map", "0:v", "-map", "[a]"]
    elif audio:
        final += ["-map", "0:v", "-map", "1:a"]
    final += ["-shortest", "-movflags", "+faststart", str(out)]
    cmds.append(final)
    return cmds


def compose(storyboard, out, run=subprocess.run):
    sb = json.loads(Path(storyboard).read_text(encoding="utf-8"))
    out = Path(out)
    out.parent.mkdir(parents=True, exist_ok=True)
    total = sum(float(s["duration"]) for s in sb["shots"])
    if total > 60:
        raise SystemExit(f"总时长 {total} 秒，超过 60 秒上限（0043）")
    srt = out.with_suffix(".srt")
    srt.write_text(build_srt(sb["shots"]), encoding="utf-8")
    for cmd in compose_commands(sb, Path(storyboard).parent, out, srt):
        run(cmd, check=True, capture_output=True)
    return out


# ---------- check ----------

SKIP = set(" \t\r\n　，。、；：！？“”‘’（）()[]【】,.;:!?\"'—-…·")


def squash(text):
    """去空白与标点，返回 (字符串, 每个字符所在行号)。"""
    chars, rows = [], []
    for ln, line in enumerate(text.splitlines(), 1):
        for c in line:
            if c not in SKIP:
                chars.append(c.lower())
                rows.append(ln)
    return "".join(chars), rows


def check_overlap(candidate, source, allow=(), max_run=8):
    """找出与原稿连续相同超过 max_run 字的片段，返回 [(候选稿行号, 长度)]，不输出原文。
    allow 中的术语、公式、固定句型在两边都替换成占位符后再比。"""
    cand, rows = squash(candidate)
    src, _ = squash(source)
    for term in sorted((squash(a)[0] for a in allow), key=len, reverse=True):
        if term:
            cand = cand.replace(term, "\0" * len(term))
            src = src.replace(term, "\1" * len(term))
    n = max_run + 1
    grams = {src[i:i + n] for i in range(len(src) - n + 1)}
    hit = [i for i in range(len(cand) - n + 1) if cand[i:i + n] in grams]
    runs = []
    for i in hit:
        if runs and i == runs[-1][1] + 1:
            runs[-1][1] = i
        else:
            runs.append([i, i])
    return [(rows[a], b - a + n) for a, b in runs]


def cmd_check(args):
    read = lambda p: Path(p).read_text(encoding="utf-8")
    source = "\n".join(read(p) for p in args.source)
    allow = [x for x in read(args.allow).splitlines() if x.strip()] if args.allow else []
    hits = check_overlap(read(args.candidate), source, allow, args.max_run)
    for line, length in hits:
        print(f"{args.candidate}: 第 {line} 行起连续 {length} 字与原稿相同（上限 {args.max_run}）")
    print(f"原创比对：{len(hits)} 处超限")
    return 1 if hits else 0


# ---------- film（S-59-e） ----------
# 请求体与结果按私有库 POST /v1/films（FilmIn / MaterialsIn / StoryIn）与 GET /v1/films/{id}
# （gateway_films._out → films.film_dict）组；字段名集中在 build_film_body 与 film_result。
# 教材 PDF 只从本机路径读，不进仓库、不写日志。

DONE = ("done",)
FAIL = ("failed",)
WAIT_HUMAN = ("review_article", "review_plan", "review_design", "review_shots", "review_keys")
DURATIONS = (15, 30, 60)
STORY_LIMITS = {"audience": 300, "tone": 300, "characters": 600, "visual_style": 200, "length": 200,
                "must": 600, "avoid": 600, "review_rules": 600}
HINT_LIMIT = 300
PAGES_LIMIT = 100
STYLE_LIMIT = 20
FILE_B64_LIMIT = 28_000_000


def load_directions(path):
    return json.loads(Path(path).read_text(encoding="utf-8"))


def select_films(directions, subject, film_ids=None):
    sub = directions["subjects"][subject]
    films = sub["films"]
    if film_ids:
        films = [f for f in films if f["id"] in film_ids]
    return sub, films


def _story(story):
    """只留 StoryIn 认识的字段；超长在本地报错，不等接口 422。"""
    out = {}
    for k, v in (story or {}).items():
        if k not in STORY_LIMITS:
            raise ValueError(f"故事设定没有 {k} 这一项（可用：{'、'.join(STORY_LIMITS)}）")
        v = str(v)
        if len(v) > STORY_LIMITS[k]:
            raise ValueError(f"故事设定 {k} 超过 {STORY_LIMITS[k]} 字")
        out[k] = v
    return out


def build_film_body(directions, sub, film, pdf_path, pages):
    """pages 形如 "12-20"。故事设定放在 materials.story，PDF 以 base64 放在 materials.files；
    顶层没有 story（接口会 422）。duration 只能是 15、30、60。"""
    d = directions.get("defaults", {})
    duration = d.get("duration", 60)
    if duration not in DURATIONS:
        raise ValueError(f"duration 只能是 15、30 或 60，现在是 {duration!r}")
    hint = film.get("hint", "")
    if len(hint) > HINT_LIMIT:
        raise ValueError(f"story_hint 超过 {HINT_LIMIT} 字")
    if len(str(pages)) > PAGES_LIMIT:
        raise ValueError(f"页码超过 {PAGES_LIMIT} 字")
    style = d.get("style", "")
    if len(style) > STYLE_LIMIT:
        raise ValueError(f"style 超过 {STYLE_LIMIT} 字")
    data = base64.b64encode(Path(pdf_path).read_bytes()).decode()
    if len(data) > FILE_B64_LIMIT:
        raise ValueError("教材 PDF 太大（接口上限约 20MB），请只截取需要的页")
    return {
        "materials": {
            "files": [{"name": Path(pdf_path).name, "data_base64": data, "pages": str(pages)}],
            "writing": d.get("writing", "story"),
            "story_hint": hint,
            "story": _story(sub.get("story")),
        },
        "duration": duration, "aspect_ratio": d.get("aspect_ratio", "16:9"),
        "language": d.get("language", "chinese"), "music": d.get("music", True),
        "mode": d.get("mode", "ai"), "style": style,
    }


def film_result(st):
    """从 GET /v1/films/{id} 取 (成片签名地址, 字幕文本)。
    成片在 files.final.url；接口不给字幕文件，字幕是 shots[].subtitle，每段一行。"""
    final = (st.get("files") or {}).get("final") or {}
    lines = [str(s.get("subtitle") or "").strip() for s in st.get("shots") or []]
    text = "\n".join(x for x in lines if x)
    return final.get("url"), (text + "\n" if text else "")


def run_films(cfg, directions, subject, pdf, pages_map, out_dir, film_ids=None,
              wait=True, sleep=time.sleep, **kw):
    """逐部提交、查进度、收片。已有成片跳过；提交编号记在 <id>.job，续跑时直接查进度。
    返回 (完成, 跳过, 留待下次, 失败)。"""
    sub, films = select_films(directions, subject, film_ids)
    out_dir = Path(out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    done, skipped, pending, failed = [], [], [], []
    for idx, f in enumerate(films):
        fid = f["id"]
        mp4, subs, job = out_dir / f"{fid}.mp4", out_dir / f"{fid}.subtitles.txt", out_dir / f"{fid}.job"
        if mp4.is_file() and mp4.stat().st_size > 0:
            skipped.append(fid)
            continue
        try:
            if job.is_file():
                tid = job.read_text(encoding="utf-8").strip()
            else:
                pages = pages_map.get(fid)
                if not pages:
                    raise RuntimeError("页码表里没有这一部")
                body = build_film_body(directions, sub, f, pdf, pages)
                resp = request_json(cfg, "POST", "/v1/films", body, sleep=sleep, **kw)
                tid = resp.get("id")
                if tid is None:
                    raise RuntimeError("提交后没有返回作品编号")
                job.write_text(str(tid), encoding="utf-8")
            for _ in range(POLL_LIMIT if wait else 1):
                st = request_json(cfg, "GET", f"/v1/films/{tid}", sleep=sleep, **kw)
                status = st.get("status")
                if status in DONE:
                    break
                if status in FAIL:
                    job.unlink(missing_ok=True)
                    raise RuntimeError(f"成片任务失败：{st.get('error') or status}")
                if status in WAIT_HUMAN:  # AI 审核没改好等人确认：留到下次，编号保留
                    break
                if wait:
                    sleep(POLL_SECONDS)
            else:
                pending.append(fid)
                continue
            if status in WAIT_HUMAN:
                pending.append(fid)
                continue
            url, sub_text = film_result(st)
            if not url:
                raise RuntimeError("任务完成但没有成片地址")
            data = fetch_url(cfg, url, sleep=sleep, **kw)
            if sub_text:
                subs.write_text(sub_text, encoding="utf-8")
            tmp = mp4.with_name(mp4.name + ".part")
            tmp.write_bytes(data)
            tmp.replace(mp4)
            job.unlink(missing_ok=True)
            done.append(fid)
        except Busy:
            pending += [x["id"] for x in films[idx:] if not (out_dir / f"{x['id']}.mp4").is_file()]
            break
        except Exception as e:  # 单部失败不拖垮整批
            failed.append((fid, str(e)))
    return done, skipped, pending, failed


def cmd_film(args):
    cfg = Config()
    cfg.validate()
    pages_map = json.loads(Path(args.pages).read_text(encoding="utf-8"))
    done, skipped, pending, failed = run_films(
        cfg, load_directions(args.directions), args.subject, args.pdf, pages_map, args.out_dir,
        film_ids=args.film or None, wait=not args.no_wait)
    print(f"完成 {len(done)}，跳过 {len(skipped)}，留待下次 {len(pending)}，失败 {len(failed)}")
    for i, msg in failed:
        print(f"失败 {i}: {msg}")
    rc = 1 if failed else 0
    if args.source:  # 字幕文本与教材原稿比对，只报行号与长度
        source = "\n".join(Path(x).read_text(encoding="utf-8") for x in args.source)
        for fid in done + skipped:
            subs = Path(args.out_dir) / f"{fid}.subtitles.txt"
            if subs.is_file():
                for line, length in check_overlap(subs.read_text(encoding="utf-8"), source,
                                                  max_run=args.max_run):
                    print(f"{fid}: 字幕第 {line} 行起连续 {length} 字与教材相同（上限 {args.max_run}）")
                    rc = 1
    return rc


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = p.add_subparsers(dest="cmd", required=True)
    for k in GENERATORS:
        s = sub.add_parser(k)
        s.add_argument("--manifest", required=True)
        s.add_argument("--out-dir", required=True)
    s = sub.add_parser("compose")
    s.add_argument("--storyboard", required=True)
    s.add_argument("--out", required=True)
    s = sub.add_parser("check")
    s.add_argument("--candidate", required=True)
    s.add_argument("--source", required=True, nargs="+")
    s.add_argument("--allow")
    s.add_argument("--max-run", type=int, default=8)
    s = sub.add_parser("film")
    s.add_argument("--directions", default=str(Path(__file__).with_name("film_directions.json")))
    s.add_argument("--subject", required=True)
    s.add_argument("--pdf", required=True, help="本机教材 PDF 路径")
    s.add_argument("--pages", required=True, help="页码表 JSON：片子编号 到 页码范围")
    s.add_argument("--out-dir", required=True)
    s.add_argument("--film", action="append", help="只做指定片子编号，可重复")
    s.add_argument("--no-wait", action="store_true", help="只查一次进度，未好则留到下次")
    s.add_argument("--source", nargs="*", help="教材文本，用于比对字幕是否照抄")
    s.add_argument("--max-run", type=int, default=8)
    args = p.parse_args(argv)
    if args.cmd == "film":
        return cmd_film(args)
    if args.cmd == "check":
        return cmd_check(args)
    if args.cmd == "compose":
        print("成片：", compose(args.storyboard, args.out))
        return 0
    cfg = Config()
    cfg.validate()
    done, skipped, pending, failed = run_manifest(cfg, args.cmd, args.manifest, args.out_dir)
    print(f"完成 {len(done)}，跳过 {len(skipped)}，留待下次 {len(pending)}，失败 {len(failed)}")
    for i, msg in failed:
        print(f"失败 {i}: {msg}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
