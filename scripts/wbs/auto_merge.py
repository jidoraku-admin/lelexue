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
PASS_RE = re.compile(r"(?<![不未])通过")
CONCLUSION_LINE = re.compile(r"^\s*[-*]?\s*\**结论\**\s*[：:](.*)$", re.M)
NEGATED = re.compile(r"(无|不|毋)需要?再?(修复|修改)")
SELF_CHECK_PREFIX = "科目循环"
OK_CONCLUSIONS = ("success", "skipped", "neutral")
BAD_STATES = ("dirty", "blocked", "behind", "draft", "unknown", None)
WBS_ONLY = re.compile(r"^docs/planning/wbs-[^/]+\.md$")


def classify(bodies, head_sha):
    """返回 'pass' / 'fail' / 'none'：只看含 head sha 前 7 位的结论正文，以时间上最后一条为准。

    bodies 须按时间先后排列。先「不通过」后对同一 head 重审「通过」时取通过
    （例：审核在本分支补改后留言「新 head X，待重审」带了「不通过」，随后对 X 重审通过）；
    先通过后又「需修复」则取不通过。
    """
    s7 = head_sha[:7]
    verdict = "none"
    for body in bodies:
        if not body or s7 not in body:
            continue
        # 「无需再修改」「无需修复」「不需要修改」是否定说法，不算不通过（#2984 因快速通道留言「无需再修改」被判 fail）
        body = NEGATED.sub("", body)
        # 有「结论：」行时只看最后一条结论行：正文里引用旧结论（「此前「暂不通过」的原因已消除」）不算（#4143）
        lines = CONCLUSION_LINE.findall(body)
        if lines and (PASS_RE.search(lines[-1]) or any(w in lines[-1] for w in FAIL_WORDS)):
            body = lines[-1]
        # 以正文中先出现的结论为准：「审核通过。…上一条「需修改」的两项已解决」是通过（#2984）
        fail_at = min((body.find(w) for w in FAIL_WORDS if w in body), default=-1)
        m = PASS_RE.search(body)
        pass_at = m.start() if m else -1
        if fail_at >= 0 and (pass_at < 0 or fail_at < pass_at):
            verdict = "fail"
        elif pass_at >= 0:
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


FREEZE_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                           "docs", "automation", "merge-freeze.json")
# 冻结时不受影响的改动：只加测试（不碰基准图）、只改数据、文档。
FREEZE_EXEMPT = re.compile(
    r"^(docs/|(apps/[^/]+|packages/[^/]+)/(assets/|test/(?!goldens/)))")


def frozen(pr, files, now=None, freeze=None):
    """合并冻结（临时、可撤回）：删掉 docs/automation/merge-freeze.json 或过了 until 即解除。
    返回原因字符串（冻结中）或 None。"""
    if freeze is None:
        try:
            freeze = json.load(open(FREEZE_FILE, encoding="utf-8"))
        except (OSError, ValueError):
            return None
    import datetime
    now = now or datetime.datetime.now(datetime.timezone.utc)
    try:
        until = datetime.datetime.fromisoformat(freeze["until"].replace("Z", "+00:00"))
    except (KeyError, ValueError):
        return None
    if now >= until or pr.get("number") in freeze.get("allow_prs", []):
        return None
    prefixes = tuple(freeze.get("paths", ["apps/", "packages/shared/"]))
    hit = [f for f in files if f.startswith(prefixes) and not FREEZE_EXEMPT.match(f)]
    if hit:
        return f"合并冻结至 {freeze['until']}（{freeze.get('reason', '')}）"
    return None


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
    fz = frozen(pr, files)
    if fz:
        return False, fz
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


def main(n, tries=10):
    repo = os.environ["GITHUB_REPOSITORY"]
    files = lines(f"repos/{repo}/pulls/{n}/files?per_page=100", "--jq", ".[].filename|tojson")
    timed = lines(f"repos/{repo}/issues/{n}/comments?per_page=100", "--jq", "[.[]|[.created_at,.body]][]|tojson")
    timed += lines(f"repos/{repo}/pulls/{n}/reviews?per_page=100", "--jq", "[.[]|[.submitted_at,.body]][]|tojson")
    bodies = [b for _, b in sorted(timed, key=lambda t: t[0] or "")]
    ok, why = False, "未判定"
    for i in range(tries):  # 其他检查未完成或 mergeable_state 未算出时稍等重试
        pr = json.loads(gh(f"repos/{repo}/pulls/{n}"))
        sha = pr["head"]["sha"]
        check_runs = lines(f"repos/{repo}/commits/{sha}/check-runs?per_page=100",
                           "--jq", ".check_runs[]|tojson")
        runs = lines(f"repos/{repo}/actions/runs?head_sha={sha}&per_page=100",
                     "--jq", ".workflow_runs[]|{name,status,conclusion}|tojson")
        ok, why = decide(pr, files, bodies, check_runs, runs)
        retry = not ok and ("未完成" in why or why == "mergeable_state=unknown"
                            or why == "mergeable_state=None")
        if not retry or i == tries - 1:
            break
        time.sleep(30)
    print(f"PR #{n}: {'合并' if ok else '不合并'}（{why}）")
    if ok:
        # 合并前再取一次最新 head：判定用的审核与检查必须对应分支最新提交，不一致就不合并
        latest = json.loads(gh(f"repos/{repo}/pulls/{n}"))["head"]["sha"]
        if latest != pr["head"]["sha"]:
            print(f"PR #{n}: 不合并（判定后分支又有新提交 {latest[:7]}，须对它重新审核）")
            return
        gh("-X", "PUT", f"repos/{repo}/pulls/{n}/merge",
           "-f", "merge_method=squash", "-f", f"sha={latest}")
        print(f"已 squash 合并（head {latest[:7]}）。")


def sweep():
    """看门狗用：对所有开放、非草稿 PR 各判定一次（不等待），满足 0073 即合并。

    审核步骤末尾的合并只跑一次，当时检查未完成或 mergeable_state 未算出就会错过，
    之后没有新审核就一直挂着；看门狗在每次 PR 关闭时补扫一遍。
    """
    repo = os.environ["GITHUB_REPOSITORY"]
    nums = lines(f"repos/{repo}/pulls?state=open&per_page=100", "--jq", ".[]|select(.draft|not)|.number")
    for n in nums:
        try:
            main(str(n), tries=1)
        except Exception as e:  # 单个 PR 失败不影响其余
            print(f"PR #{n}: 判定出错（{e}）")


if __name__ == "__main__":
    if sys.argv[1] == "--sweep":
        sweep()
    else:
        main(sys.argv[1])
