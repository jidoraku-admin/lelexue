#!/usr/bin/env python3
"""S-81-i：列出五科「学」里只有文字、没有图或动画的屏（只读，不改任何文件）。

判定口径（与各科 learn 页的实际渲染规则一致）：
- 「内容屏」= 学习数据 screens 里除小检查（type=check）和要点汇总（type=keypoints）之外的屏。
- 「有画面」：
  * 英语：学习数据没有 visual 字段，LearnScreen 只含文字与词；除小检查外全部算只有文字。
  * 数学：visual 是 learn_visual.dart 里 learnVisualIds/learnDraggableIds 中的已知编号。
    配了 visual 但编号不认识 → 「配了但不通」。
  * 语文：visual.kind 为 art | cards | tap 之一（tap 须带 items）；art 还要本课配图
    lesson/u<单元>-l<课>.svg 存在，不存在 → 「配了但不通」。
  * 物理：type=sim 且有 simId，或 visual 的 template 是可拖/动画类（如 drag_param）。
    template 为 compare / step_through 只是把文字排成两栏或分步，视觉上仍是文字，
    单列「文字型演示」（总监 12-28 判定的物理第 2 节首屏即此类），不计入「只有文字」也不算有画面。
  * 化学：phenomenon 屏有 animKey，或 labdemo 屏；其余屏页面会补本课配图
    （illustration，缺省回退主插画），所以只要配图文件存在就算有画面；配图文件不存在 → 「配了但不通」。
- 「只有文字」：不满足以上、也没有「配了但不通」的内容屏。
- 「配了但不通」归 S-81-h 清单，不计入「只有文字」。

用法：check_learn_text_only.py [仓库根] [--json]；总是退出码 0（清单脚本，不做门禁）。
"""
import json
import re
import sys
from pathlib import Path

SKIP_TYPES = ("check", "keypoints")
TEXT_TEMPLATES = ("compare", "step_through")
NAMES = {"english": "英语", "math": "数学", "chinese": "语文", "physics": "物理", "chemistry": "化学"}


def _load(p):
    return json.loads(p.read_text(encoding="utf-8"))


def math_ids(root):
    src = (root / "apps/math/lib/learn/learn_visual.dart").read_text(encoding="utf-8")
    ids = set()
    for name in ("learnVisualIds", "learnDraggableIds"):
        m = re.search(name + r"\s*=\s*\{(.*?)\}\s*;", src, re.S)
        if m:
            ids |= set(re.findall(r"'([^']+)'", m.group(1)))
    return ids


def classify(subject, screen, ctx):
    """返回 'ok' | 'text' | 'broken'。"""
    if subject == "english":
        return "text"
    if subject == "math":
        v = screen.get("visual")
        if not v:
            return "text"
        return "ok" if v in ctx["math_ids"] else "broken"
    if subject == "chinese":
        v = screen.get("visual")
        if not isinstance(v, dict):
            return "text"
        k = v.get("kind")
        if k == "cards":
            return "ok"
        if k == "tap":
            return "ok" if v.get("items") else "text"
        if k == "art":
            return "ok" if ctx["art_ok"] else "broken"
        return "text"
    if subject == "physics":
        if screen.get("type") == "sim" and screen.get("simId"):
            return "ok"
        v = screen.get("visual")
        if isinstance(v, dict) and v.get("template"):
            return "textdemo" if v["template"] in TEXT_TEMPLATES else "ok"
        return "text"
    if subject == "chemistry":
        t = screen.get("type")
        if (t == "phenomenon" and screen.get("animKey")) or t == "labdemo":
            return "ok"
        return "ok" if ctx["ill_ok"] else "broken"
    raise ValueError(subject)


def sources(root):
    a = root / "apps"
    return [
        ("english", sorted((a / "english/assets/learn/pep").glob("unit*.json"))),
        ("math", sorted((a / "math/assets/pep/g3a/learn").glob("unit*.json"))),
        ("chinese", sorted((a / "chinese/assets/tongbian/g3a").glob("chinese-learn-unit*.json"))),
        ("physics", sorted((a / "physics/assets/pep/g8a/learn").glob("ch*.json"))),
        ("chemistry", sorted((a / "chemistry/assets/rj/g9a/learn").glob("unit*.json"))),
    ]


def scan(root):
    root = Path(root)
    ids = math_ids(root)
    result = {}
    for subject, files in sources(root):
        text, broken, textdemo, total = [], [], [], 0
        for f in files:
            d = _load(f)
            for lesson in d.get("lessons", []):
                art = root / "apps/chinese/assets/tongbian/g3a/lesson" / f"u{d.get('unit')}-l{lesson.get('lesson')}.svg"
                ill = root / "apps/chemistry/assets/rj/g9a" / (lesson.get("illustration") or "images/chemistry_main.svg")
                ctx = {"math_ids": ids, "art_ok": art.exists(), "ill_ok": ill.exists()}
                for i, s in enumerate(lesson.get("screens", [])):
                    if s.get("type") in SKIP_TYPES:
                        continue
                    total += 1
                    r = classify(subject, s, ctx)
                    item = {"file": f.name, "lesson": lesson.get("lessonId", "?"), "screen": i + 1, "type": s.get("type")}
                    if r == "text":
                        text.append(item)
                    elif r == "broken":
                        broken.append(item)
                    elif r == "textdemo":
                        textdemo.append(item)
        result[subject] = {"total": total, "text_only": text, "text_demo": textdemo, "broken": broken}
    return result


def main(argv):
    args = [a for a in argv[1:] if not a.startswith("--")]
    root = Path(args[0]) if args else Path(__file__).resolve().parents[2]
    res = scan(root)
    if "--json" in argv:
        print(json.dumps(res, ensure_ascii=False, indent=1))
        return 0
    print("科目 | 内容屏 | 只有文字 | 文字型演示 | 配了但不通")
    for s, r in res.items():
        print(f"{NAMES[s]} | {r['total']} | {len(r['text_only'])} | {len(r['text_demo'])} | {len(r['broken'])}")
    for s, r in res.items():
        for key, label in (("text_only", "只有文字"), ("text_demo", "文字型演示（compare/step_through）"), ("broken", "配了但不通")):
            if not r[key]:
                continue
            print(f"\n[{NAMES[s]}] {label}（{len(r[key])}）")
            by = {}
            for it in r[key]:
                by.setdefault((it["file"], it["lesson"]), []).append(str(it["screen"]))
            for (fn, lid), scr in by.items():
                print(f"  {fn} {lid}: 第 {','.join(scr)} 屏")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
