#!/usr/bin/env python3
"""导出已采用的纠错评价清单（S-72-d，决定 0092，docs/architecture/shared/feedback.md 第 4 节）。

读 GET /api/identity/admin/feedback/adopted（status=adopted 与 status=done），
按 owner 写 docs/feedback/adopted/<科目>.md。只输出白名单字段，不含账号。
已处理（done）条目移到文末「已处理」。同样输入重复运行结果相同。

用法：
  export_adopted.py --base-url https://host --out docs/feedback/adopted   # 令牌读环境变量 LELEXUE_OPERATOR_TOKEN
  export_adopted.py --input sample.json --out DIR                          # 离线样例，不连服务
"""
import argparse
import json
import os
import sys
import urllib.request

OWNER_NAMES = {
    "english": "英语", "math": "数学", "chinese": "语文",
    "physics": "物理", "chemistry": "化学", "shared": "共通",
}
CATEGORY_NAMES = {
    "content_error": "内容错误", "picture_sound": "画面或声音问题",
    "too_hard_easy": "太难或太简单", "not_fun": "不好玩",
    "bug": "卡住或打不开", "other": "其他",
}
ROLE_NAMES = {"teacher": "老师", "student": "学生", "parent": "家长"}


def one_line(value):
    return " ".join(str(value).split())


def location(item):
    parts = [OWNER_NAMES.get(item.get("subject"), item.get("subject"))]
    for key, label in (("unit", "单元"), ("lesson", "课")):
        if item.get(key) not in (None, ""):
            parts.append(f"{label} {item[key]}")
    if item.get("target_id"):
        parts.append(str(item["target_id"]))
    if item.get("position_sec") is not None:
        parts.append(f"{item['position_sec']} 秒")
    if item.get("scene_id"):
        parts.append(f"画面/状态 {item['scene_id']}")
    return "，".join(str(p) for p in parts if p)


def render_item(item):
    lines = [f"### #{item['id']}"]
    lines.append(f"- 位置：{one_line(location(item))}")
    lines.append(f"- 类别：{CATEGORY_NAMES.get(item.get('category'), item.get('category') or '')}")
    lines.append(f"- 提交人身份：{ROLE_NAMES.get(item.get('submitter_role'), item.get('submitter_role') or '')}")
    lines.append(f"- 原文：{one_line(item.get('text') or '')}")
    lines.append(f"- 怎么改：{one_line(item.get('adopt_note') or '')}")
    return "\n".join(lines)


def render_file(name, items):
    items = sorted(items, key=lambda i: int(i["id"]))
    todo = [i for i in items if i.get("status") != "done"]
    done = [i for i in items if i.get("status") == "done"]
    out = [f"# {name} 已采用的纠错评价清单", "",
           "由 scripts/feedback/export_adopted.py 生成，不含账号；改完后在后台标已处理。", "",
           "## 待处理", ""]
    out.append("\n\n".join(render_item(i) for i in todo) if todo else "（无）")
    out += ["", "## 已处理", ""]
    out.append("\n\n".join(render_item(i) for i in done) if done else "（无）")
    return "\n".join(out) + "\n"


def group_by_owner(items):
    groups = {}
    for item in items:
        owner = item.get("owner") or item.get("subject") or "shared"
        groups.setdefault(OWNER_NAMES.get(owner, owner), []).append(item)
    return groups


def write_all(items, out_dir):
    os.makedirs(out_dir, exist_ok=True)
    written = []
    for name, group in sorted(group_by_owner(items).items()):
        path = os.path.join(out_dir, f"{name}.md")
        with open(path, "w", encoding="utf-8") as f:
            f.write(render_file(name, group))
        written.append(path)
    return written


def snake(key):
    return "".join("_" + c.lower() if c.isupper() else c for c in key)


def normalize(item):
    """identity 服务回小驼峰（positionSec），样例用下划线；统一成下划线，已有的下划线键优先。"""
    out = {snake(k): v for k, v in item.items()}
    out.update({k: v for k, v in item.items() if k == snake(k)})
    return out


def unwrap(data):
    items = data.get("items", []) if isinstance(data, dict) else data
    return [normalize(i) for i in items]


def fetch(base_url, token, status):
    url = f"{base_url.rstrip('/')}/api/identity/admin/feedback/adopted?status={status}"
    headers = {"X-Lelexue-Operator-Token": token}
    caller = os.environ.get("LELEXUE_CALLER")
    svc_key = os.environ.get("LELEXUE_SERVICE_KEY")
    if caller and svc_key:  # identity 全部接口要求服务密钥（0015）
        headers["X-Lelexue-Caller"] = caller
        headers["X-Lelexue-Service-Key"] = svc_key
    req = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(req, timeout=30) as resp:
        return unwrap(json.load(resp))


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    p.add_argument("--base-url")
    p.add_argument("--input", help="离线 JSON 样例，给出则不连服务")
    p.add_argument("--out", default="docs/feedback/adopted")
    args = p.parse_args(argv)
    if args.input:
        with open(args.input, encoding="utf-8") as f:
            items = unwrap(json.load(f))
    else:
        token = os.environ.get("LELEXUE_OPERATOR_TOKEN")
        if not args.base_url or not token:
            p.error("需要 --base-url 与环境变量 LELEXUE_OPERATOR_TOKEN，或用 --input")
        items = fetch(args.base_url, token, "adopted") + fetch(args.base_url, token, "done")
    for path in write_all(items, args.out):
        print(path)
    return 0


if __name__ == "__main__":
    sys.exit(main())
