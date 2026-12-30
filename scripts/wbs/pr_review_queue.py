#!/usr/bin/env python3
"""审核队列：以开放 PR 为准（S-44-01，决定 0070）。只读，不改任何文件。

用法：python3 scripts/wbs/pr_review_queue.py <科目键，如 math|shared|all> [--json]
队列项 = 开放、非草稿、且「当前 head sha 尚无审核结论」的 PR。
- 归属：按分支前缀（docs/automation/subjects.json 的 branch_prefix）；bot/<科目>- 前缀同样归该科目；
  其余（plan/、wbs/ 等基础设施分支）归 shared。
- 审核结论：PR 评论或 review 中，正文含 head sha 前 7 位，且含「审核结论」「审核通过」「审核不通过」「需修改」之一。
- CI 还没跑完（flutter 检查未完成，或「PR Flutter 检查」工作流运行还在排队/运行）的 PR 暂不入队：
  审核太早会得出「需修改（待 CI）」，之后没人重审（#7186 因此多次被拒）。CI 跑完后才入队；
  正文含「待 CI」的旧结论不算审核结论，CI 跑完后会重新入队。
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


SUBJECT_APPS = ("english", "math", "chinese", "physics", "chemistry")


def matches_prefix(ref, keys_prefixes):
    return any(ref.startswith(pre) or ref.startswith("bot/%s-" % key) for key, pre in keys_prefixes)


def subject_from_files(paths):
    """分支名匹配不到科目时按改动路径判断（#1942 同款思路）：
    全部文件都属于同一学科（apps/<学科>/、该科 WBS、docs/product|data/<学科>…）才归该科，其余（跨科、改 shared 等）归共通。"""
    owners = set()
    for f in paths:
        owner = "shared"
        for k in SUBJECT_APPS:
            if (f.startswith("apps/%s/" % k) or f == "docs/planning/wbs-%s.md" % k
                    or f.startswith("docs/product/%s" % k) or f.startswith("docs/data/%s-" % k)
                    or f.startswith("docs/data/media/%s-" % k)):
                owner = k
                break
        owners.add(owner)
    return owners.pop() if len(owners) == 1 else "shared"


def has_verdict(texts, sha):
    short = sha[:7]
    # 「待 CI」的结论是因为检查没跑完而没给出实质结论，不算已审
    return any(short in t and any(k in t for k in VERDICT) and "待 CI" not in t
               and "待CI" not in t for t in texts)


def ci_pending(sha):
    """该 head 的 CI 是否还没跑完：flutter 检查未完成，或「PR Flutter 检查」运行未结束（排队时检查尚未创建）。"""
    try:
        cr = subprocess.run(
            ["gh", "api", "repos/%s/commits/%s/check-runs?per_page=100" % (REPO, sha),
             "--jq", '[.check_runs[]|select(.name=="flutter")|.status]|join(",")'],
            capture_output=True, text=True, check=True).stdout.strip()
        if cr and any(x != "completed" for x in cr.split(",")):
            return True
        runs = subprocess.run(
            ["gh", "api", "repos/%s/actions/runs?head_sha=%s&per_page=50" % (REPO, sha),
             "--jq", '[.workflow_runs[]|select(.name=="PR Flutter 检查" and .status!="completed")]|length'],
            capture_output=True, text=True, check=True).stdout.strip()
        return int(runs or 0) > 0
    except Exception:
        return False  # 查不到就按原行为入队，不因接口抖动让 PR 永远没人审


RED_FIX_WORDS = ("修 main", "main 上", "红灯", "红测试", "hotfix", "修复 main")


def is_red_fix(title):
    """main 或共用检查红灯的修复 PR：排审核队列最前（它不合并，别的 PR 的检查都跟着红）。"""
    return any(w in (title or "") for w in RED_FIX_WORDS)


def blocked_count(pr, all_open):
    """挡住几个 PR：以本 PR 分支为底的叠放 PR，加上标题或正文提到 #本PR号 的其他开放 PR。"""
    n, ref = pr["number"], pr["head"]["ref"]
    tag = "#%d" % n
    cnt = 0
    for o in all_open:
        if o["number"] == n or o.get("draft"):
            continue
        text = (o.get("title") or "") + " " + (o.get("body") or "")
        if o["base"]["ref"] == ref or any(t == tag for t in text.replace("）", " ").replace("(", " ").replace(")", " ").replace("，", " ").replace(",", " ").split()):
            cnt += 1
    return cnt


def build_queue(key="all"):
    subs = json.load(open("docs/automation/subjects.json", encoding="utf-8"))["subjects"]
    kp = [(s["key"], s["branch_prefix"]) for s in subs if s.get("enabled")]
    queue = []
    all_open = gh_list("repos/%s/pulls?state=open&per_page=100" % REPO)
    for pr in all_open:
        if pr.get("draft"):
            continue
        n, sha, ref = pr["number"], pr["head"]["sha"], pr["head"]["ref"]
        subj = subject_of(ref, kp)
        if subj == "shared" and not matches_prefix(ref, kp):
            try:  # claude/、plan/ 等分支：按改动路径归科（云端线程只能推 claude/ 分支）
                files = [f["filename"] for f in gh_list("repos/%s/pulls/%d/files?per_page=100" % (REPO, n))]
                if files:
                    subj = subject_from_files(files)
            except Exception:
                pass
        if key != "all" and subj != key:
            continue
        texts = [c.get("body") or "" for c in gh_list("repos/%s/issues/%d/comments?per_page=100" % (REPO, n))]
        texts += [r.get("body") or "" for r in gh_list("repos/%s/pulls/%d/reviews?per_page=100" % (REPO, n))]
        if has_verdict(texts, sha):
            continue
        if ci_pending(sha):
            continue
        queue.append({"pr": n, "subject": subj, "head_sha": sha, "title": pr["title"],
                      "red_fix": is_red_fix(pr["title"]), "blocks": blocked_count(pr, all_open)})
    # 先后顺序：红灯修复最前；其次按「挡住几个 PR」从多到少；同级按 PR 号（旧的先审）
    queue.sort(key=lambda x: (not x["red_fix"], -x["blocks"], x["pr"]))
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
