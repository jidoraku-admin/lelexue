#!/usr/bin/env python3
"""审核通过自动合并（决定 0073，S-44-04）。

用法：python3 scripts/wbs/auto_merge.py <PR号>   环境：GH_TOKEN、GITHUB_REPOSITORY
满足全部条件才 squash 合并（带 head sha 校验）：
  - PR open、非草稿、分支不是 main；
  - 当前 head sha 前 7 位出现在审核结论评论/review 中，结论为通过，
    且同一 head 无「不通过」「需修复」「需修改」结论；
  - 当前 head 的检查：忽略名称以「科目循环」开头的检查（合并步骤本身就跑在该作业里，
    它在 PR 上永远是进行中，会让 mergeable_state 恒为 unstable）；其余检查须已完成且结论为
    success/skipped/neutral；
  - 当前 head 的 workflow 运行无 action_required（待批准运行视为未通过）；
    只改 docs/planning/wbs-*.md 的 PR 除外；
  - mergeable_state 不是 dirty/blocked/behind/draft/unknown（unstable 由上面的检查判定代替）；
  - 不改动 .github/workflows（此类 PR 不自动合并）。
"""
import json
import os
import re
import subprocess
import sys
import time

FAIL_WORDS = ("不通过", "需修复", "需修改")
SELF_CHECK_PREFIX = "科目循环"
OK_CONCLUSIONS = ("success", "skipped", "neutral")
BAD_STATES = ("dirty", "blocked", "behind", "draft", "unknown", None)
WBS_ONLY = re.compile(r"^docs/planning/wbs-[^/]+\.md$")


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


def checks_ok(check_runs, runs, files):
    """返回 (是否通过, 原因)。check_runs 为当前 head 的 check-runs，runs 为当前 head 的 workflow 运行。"""
    for c in check_runs:
        name = c.get("name") or ""
        if name.startswith(SELF_CHECK_PREFIX):
            continue
        if c.get("status") != "completed":
            return False, f"检查「{name}」未完成"
        if c.get("conclusion") not in OK_CONCLUSIONS:
            return False, f"检查「{name}」结论为 {c.get('conclusion')}"
    wbs_only = bool(files) and all(WBS_ONLY.match(f) for f in files)
    if not wbs_only:
        for r in runs:
            if r.get("conclusion") == "action_required" or r.get("status") == "action_required":
                return False, f"运行「{r.get('name')}」待批准（action_required）"
    return True, "检查通过"


def decide(pr, files, bodies, check_runs=(), runs=()):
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
    st = pr.get("mergeable_state")
    if st in BAD_STATES:
        return False, f"mergeable_state={st}"
    ok, why = checks_ok(check_runs, runs, files)
    if not ok:
        return False, why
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
    files = lines(f"repos/{repo}/pulls/{n}/files?per_page=100", "--jq", ".[].filename|tojson")
    bodies = lines(f"repos/{repo}/issues/{n}/comments?per_page=100", "--jq", ".[].body|tojson")
    bodies += lines(f"repos/{repo}/pulls/{n}/reviews?per_page=100", "--jq", ".[].body|tojson")
    ok, why = False, "未判定"
    for i in range(10):  # 其他检查未完成或 mergeable_state 未算出时稍等重试
        pr = json.loads(gh(f"repos/{repo}/pulls/{n}"))
        sha = pr["head"]["sha"]
        check_runs = lines(f"repos/{repo}/commits/{sha}/check-runs?per_page=100",
                           "--jq", ".check_runs[]|tojson")
        runs = lines(f"repos/{repo}/actions/runs?head_sha={sha}&per_page=100",
                     "--jq", ".workflow_runs[]|{name,status,conclusion}|tojson")
        ok, why = decide(pr, files, bodies, check_runs, runs)
        retry = not ok and ("未完成" in why or why == "mergeable_state=unknown"
                            or why == "mergeable_state=None")
        if not retry:
            break
        time.sleep(30)
    print(f"PR #{n}: {'合并' if ok else '不合并'}（{why}）")
    if ok:
        gh("-X", "PUT", f"repos/{repo}/pulls/{n}/merge",
           "-f", "merge_method=squash", "-f", f"sha={pr['head']['sha']}")
        print("已 squash 合并。")


if __name__ == "__main__":
    main(sys.argv[1])
