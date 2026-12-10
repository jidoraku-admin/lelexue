#!/usr/bin/env python3
"""审核队列：以开放 PR 为准（S-44-01，决定 0070）。只读，不改任何文件。

用法：python3 scripts/wbs/pr_review_queue.py <科目键，如 math|shared|all> [--json]
队列项 = 开放、非草稿、且「当前 head sha 尚无审核结论」的 PR。
- 归属：按分支前缀（docs/automation/subjects.json 的 branch_prefix）；bot/<科目>- 前缀同样归该科目；
  其余（plan/、wbs/ 等基础设施分支）归 shared。
- 审核结论：PR 评论或 review 中，正文含 head sha 前 7 位，且含「审核结论」「审核通过」「审核不通过」「需修改」之一。
- 每个 PR 一条，互不依赖；调用方可按条并行派给本科审核泳道。
- 不依赖 WBS 状态字符串与正则，也不需要「待审」行；找不到对应审核行不影响入队。
"""
import json
import os
import subprocess
import sys

REPO = os.environ.get("GITHUB_REPOSITORY", "jidoraku-admin/lelexue")
VERDICT = ("审核结论", "审核通过", "审核不通过", "需修改")


def gh_list(path):
    out = subprocess.run(["gh", "api", "--paginate", path, "--jq", ".[]"],
                         capture_output=True, text=True, check=True).stdout
    return [json.loads(line) for line in out.splitlines() if line.strip()]


def subject_of(ref, keys_prefixes):
    for key, pre in keys_prefixes:
        if ref.startswith(pre):
            return key
    for key, _ in keys_prefixes:
        if ref.startswith("bot/%s-" % key):
            return key
    return "shared"


def has_verdict(texts, sha):
    short = sha[:7]
    return any(short in t and any(k in t for k in VERDICT) for t in texts)


def build_queue(key="all"):
    subs = json.load(open("docs/automation/subjects.json", encoding="utf-8"))["subjects"]
    kp = [(s["key"], s["branch_prefix"]) for s in subs if s.get("enabled")]
    queue = []
    for pr in gh_list("repos/%s/pulls?state=open&per_page=100" % REPO):
        if pr.get("draft"):
            continue
        n, sha, ref = pr["number"], pr["head"]["sha"], pr["head"]["ref"]
        subj = subject_of(ref, kp)
        if key != "all" and subj != key:
            continue
        texts = [c.get("body") or "" for c in gh_list("repos/%s/issues/%d/comments?per_page=100" % (REPO, n))]
        texts += [r.get("body") or "" for r in gh_list("repos/%s/pulls/%d/reviews?per_page=100" % (REPO, n))]
        if has_verdict(texts, sha):
            continue
        queue.append({"pr": n, "subject": subj, "head_sha": sha, "title": pr["title"]})
    return queue


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    q = build_queue(args[0] if args else "all")
    if "--json" in sys.argv:
        print(json.dumps(q, ensure_ascii=False))
    else:
        for x in q:
            print("#%d [%s] %s %s" % (x["pr"], x["subject"], x["head_sha"][:7], x["title"]))
        if not q:
            print("无待审 PR")
