#!/usr/bin/env python3
"""审核通过自动合并（决定 0073，S-44-04）。

用法：python3 scripts/wbs/auto_merge.py <PR号>   环境：GH_TOKEN、GITHUB_REPOSITORY
满足全部条件才 squash 合并（带 head sha 校验）：
  - PR open、非草稿、分支不是 main；
  - 当前 head sha 前 7 位出现在审核结论评论/review 中，结论为通过，
    且同一 head 无「不通过」「需修复」「需修改」结论；
  - mergeable_state 为 clean；
  - 不改动 .github/workflows（此类 PR 不自动合并）。
"""
import json
import os
import subprocess
import sys
import time

FAIL_WORDS = ("不通过", "需修复", "需修改")


def classify(bodies, head_sha):
    """返回 'pass' / 'fail' / 'none'：只看含 head sha 前 7 位的结论正文。"""
    s7 = head_sha[:7]
    verdict = "none"
    for body in bodies:
        if not body or s7 not in body:
            continue
        if any(w in body for w in FAIL_WORDS):
            return "fail"
        if "通过" in body:
            verdict = "pass"
    return verdict


def decide(pr, files, bodies):
    """返回 (是否合并, 原因)。"""
    if pr.get("state") != "open":
        return False, "PR 非 open"
    if pr.get("draft"):
        return False, "草稿"
    if pr["head"]["ref"] == "main":
        return False, "分支为 main"
    if any(f.startswith(".github/workflows/") for f in files):
        return False, "改动 .github/workflows，不自动合并"
    v = classify(bodies, pr["head"]["sha"])
    if v != "pass":
        return False, f"当前 head 审核结论为 {v}"
    if pr.get("mergeable_state") != "clean":
        return False, f"mergeable_state={pr.get('mergeable_state')}"
    return True, "满足 0073 全部条件"


def gh(*args):
    out = subprocess.run(["gh", "api", *args], capture_output=True, text=True)
    if out.returncode != 0:
        raise RuntimeError(out.stderr.strip())
    return out.stdout


def lines(*args):
    return [json.loads(x) for x in gh("--paginate", *args).splitlines() if x.strip()]


def main(n):
    repo = os.environ["GITHUB_REPOSITORY"]
    pr = {}
    for _ in range(6):  # 检查未完成时 mergeable_state 暂非 clean，稍等重试
        pr = json.loads(gh(f"repos/{repo}/pulls/{n}"))
        if pr.get("mergeable_state") == "clean":
            break
        time.sleep(20)
    files = lines(f"repos/{repo}/pulls/{n}/files", "--jq", ".[].filename|tojson")
    bodies = lines(f"repos/{repo}/issues/{n}/comments", "--jq", ".[].body|tojson")
    bodies += lines(f"repos/{repo}/pulls/{n}/reviews", "--jq", ".[].body|tojson")
    ok, why = decide(pr, files, bodies)
    print(f"PR #{n}: {'合并' if ok else '不合并'}（{why}）")
    if ok:
        gh("-X", "PUT", f"repos/{repo}/pulls/{n}/merge",
           "-f", "merge_method=squash", "-f", f"sha={pr['head']['sha']}")
        print("已 squash 合并。")


if __name__ == "__main__":
    main(sys.argv[1])
