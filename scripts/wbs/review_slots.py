#!/usr/bin/env python3
"""审核槽按余量自动伸缩并按行派发（决定 0074 第 2、3 条，WBS S-44-05）。

用法：python3 scripts/wbs/review_slots.py <科目键> [--dispatch] [--self-run <run_id>]
  不带 --dispatch 只打印计划（JSON）；带 --dispatch 则按计划派发 review_rows 运行。
  --self-run：调用方自身的运行（审核行收尾续派时排除自己，避免把自己算作占槽）。

规则（决定 0074）：
- 起点：docs/automation/subjects.json 的 review_slots（缺省 1）。
- 上限：仓库变量 ACTIONS_CONCURRENCY_CAP（默认 20，托管并发），预留 4 个作业给 PR 检查与审核模式；按 SELF_HOSTED_JOBS 落在自托管上的运行不计入。
- 加槽：无排队作业、进行中作业 < 上限 − 4、1 小时内无限流时，按待审行数比例追加，每轮每科最多 +1，单科不超过其待审行数。
- 收槽：有排队、进行中达到上限 − 4 时（用户 12-11 起不再因 Claude 限流收槽），先收回追加槽，再语文、化学降到 2，再逐科降到 1。开发槽不减。
- 按行派发：运行名「审核行 <科目> <行号>」；同一行已在运行或排队时不再派发；6 小时内跑过的行不重派
  （结论为「需修改」的行等开发槽修复，避免反复审核）；已有开放 PR 回写的行不派发。
"""
import datetime as dt
import json
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

REPO = os.environ.get("GITHUB_REPOSITORY", "jidoraku-admin/lelexue")
RESERVE = 4
RUN_NAME = re.compile(r"^审核行 (\S+) (\S+)$")
LIMIT_MARK = re.compile(r"<!-- loop-ratelimit: (\S+) -->")
# 收槽顺序（决定 0074 第 3 条）：先把语文、化学降到 2，再逐科降到 1
SHRINK_STEPS = [("chinese", 2), ("chemistry", 2), ("physics", 1), ("chemistry", 1), ("chinese", 1)]


def levels(base):
    """从起点开始的逐级收槽配置列表：[起点, 语文 2, 化学 2, 物理 1, 化学 1, 语文 1]，最后一级全部为 1。"""
    out = [dict(base)]
    cur = dict(base)
    for key, n in SHRINK_STEPS:
        if key in cur and cur[key] > n:
            cur = dict(cur)
            cur[key] = n
            out.append(cur)
    floor = {k: min(v, 1) for k, v in cur.items()}
    if floor != cur:
        out.append(floor)
    return out


def plan(base, pending, running, active_jobs, queued_jobs, cap, limit_age_min):
    """计算各科审核槽目标数（纯函数，供单测）。

    base: {科目: 起点槽数}；pending: {科目: [待审行号]}；running: {科目: {运行中行号}}
    active_jobs/queued_jobs：全仓库进行中/排队作业数（含运行中的审核槽）。
    limit_age_min：最近一次限流距今分钟数，None 表示 1 小时内无限流。
    返回 (targets, mode)，mode 为 grow / hold / shrink。
    """
    budget_line = cap - RESERVE
    review_now = sum(len(v) for v in running.values())
    # 可给审核槽用的作业数 = 上限 − 预留 − 其他作业 − 排队作业
    review_budget = budget_line - (active_jobs - review_now) - queued_jobs
    work = {k: len(set(pending.get(k, [])) | set(running.get(k, set()))) for k in base}
    limited = queued_jobs > 0 or active_jobs >= budget_line or limit_age_min is not None
    if not limited:
        total_pending = sum(work.values()) or 1
        spare = max(0, review_budget - sum(base.values()))
        targets = {}
        for k, b in base.items():
            cur = len(running.get(k, set()))
            share = spare * work[k] // total_pending  # 按待审行数比例分配余量
            grow = min(cur + 1, b + share)  # 每轮每科最多 +1
            targets[k] = min(max(b, grow), max(work[k], 0)) if work[k] else 0
        return targets, "grow"
    lv = levels(base)
    if limit_age_min is not None and limit_age_min < 15:
        chosen = lv[-1]  # 刚遇限流：直接降到每科 1
    else:
        chosen = lv[-1]
        for cfg in lv:  # 从起点往下找第一个放得下的级别（追加槽已在此收回）
            if sum(cfg.values()) <= review_budget:
                chosen = cfg
                break
    return {k: min(v, work[k]) for k, v in chosen.items()}, "shrink" if chosen != lv[0] else "hold"


def pick_rows(pending, running, n):
    """按行号顺序取 n 个未在运行的待审行（同一行只派一个槽）。"""
    return [r for r in pending if r not in running][:max(0, n)]


# ---------- 以下为读取 GitHub 状态与派发（工作流内调用） ----------

def gh(path, jq=None, method=None, fields=()):
    cmd = ["gh", "api", path]
    if method:
        cmd[2:2] = ["-X", method]
    for f in fields:
        cmd += ["-f", f]
    if jq:
        cmd += ["--jq", jq]
    env = None
    if method and os.environ.get("GH_WRITE_TOKEN"):
        # 写操作（派发）用 GITHUB_TOKEN；只读查询用调用方设置的 GH_TOKEN（循环里是 LOOP_GH_TOKEN）
        env = dict(os.environ, GH_TOKEN=os.environ["GH_WRITE_TOKEN"])
    out = subprocess.run(cmd, capture_output=True, text=True, env=env)
    if out.returncode != 0:
        raise RuntimeError(out.stderr.strip()[:300])
    return out.stdout


SELF_RUN_NAME = re.compile(r"^循环 (\S+) 槽(\d+)$")


def on_self_hosted(r, jobs=None):
    """该运行是否按仓库变量 SELF_HOSTED_JOBS 落在自托管运行器上（自托管不占托管并发上限，统计时排除）。"""
    names = set(filter(None, (jobs if jobs is not None else os.environ.get("SELF_HOSTED_JOBS", "")).split(",")))
    if not names:
        return False
    path = r.get("path", "")
    if path.endswith("pr-flutter-checks.yml"):
        return "flutter" in names
    if path.endswith("loop-watchdog.yml"):
        return "watchdog" in names
    m = SELF_RUN_NAME.match(r.get("display_title") or "")
    return bool(m and path.endswith("subject-role-loop.yml") and f"{m.group(1)}-{m.group(2)}" in names)


STALE_QUEUE_MIN = 60


def stale(r, now=None):
    """排队已超过 STALE_QUEUE_MIN 分钟的运行（正常排队几分钟到几十分钟就会开始）。"""
    ts = r.get("created_at")
    if not ts:
        return False
    now = now or dt.datetime.now(dt.timezone.utc)
    t = dt.datetime.strptime(ts, "%Y-%m-%dT%H:%M:%SZ").replace(tzinfo=dt.timezone.utc)
    return (now - t).total_seconds() / 60 > STALE_QUEUE_MIN


def actions_state(self_run, cap):
    """返回 (进行中作业数, 排队作业数, {科目: {运行中审核行}})。"""
    runs = []
    # 只查三种状态（waiting/requested 极少出现）；每次调用都占仓库 GITHUB_TOKEN 每小时额度
    for st in ("in_progress", "queued", "pending"):
        runs += json.loads(gh(f"repos/{REPO}/actions/runs?status={st}&per_page=100",
                              "[.workflow_runs[] | {id, status, name, display_title, path, event, created_at}]") or "[]")
    running = {}
    for r in runs:
        if str(r["id"]) == str(self_run):
            continue
        m = RUN_NAME.match(r.get("display_title") or "")
        if m and r.get("path", "").endswith("subject-role-loop.yml"):
            running.setdefault(m.group(1), set()).add(m.group(2))
    # pending 是并发组内串行等待（本工作流自己的排队），不代表 Actions 运行器不足，不计入排队
    # 排队超过 STALE_QUEUE_MIN 分钟仍未开始的运行视为僵尸（如 12-10 的 run 48496269167、没有作业的 PR 运行），
    # 不计入排队：否则「有排队」恒成立，审核槽永远停在收缩模式，每科只剩 1～2 槽
    queued = sum(1 for r in runs if r["status"] in ("queued", "waiting", "requested") and not stale(r))
    inprog = [r for r in runs if r["status"] == "in_progress" and not on_self_hosted(r)]
    if len(inprog) >= cap - RESERVE:
        return len(inprog), queued, running  # 已到线，不再逐个查作业，省调用
    active = 0
    for r in inprog:
        # 单作业运行（其他工作流、手动派发的单槽/审核行运行）按 1 个作业计，不逐个查；
        # 只有本工作流由 PR/issue 事件触发的运行（合并后多槽）才查作业数
        if not (r.get("path", "").endswith("subject-role-loop.yml") and r.get("event") != "workflow_dispatch"):
            active += 1
            continue
        jobs = json.loads(gh(f"repos/{REPO}/actions/runs/{r['id']}/jobs?filter=latest&per_page=100",
                             "[.jobs[].status]") or "[]")
        active += sum(1 for s in jobs if s == "in_progress")
        queued += sum(1 for s in jobs if s in ("queued", "waiting"))
    # 调用方自身占一个作业，但它马上结束，不计入
    if self_run and any(str(r["id"]) == str(self_run) for r in inprog):
        active = max(0, active - 1)
    return active, queued, running


RECENT_HOURS = 1.5


def recent_rows(hours=RECENT_HOURS):
    """最近 hours 小时内已跑完的审核行运行（同一行不在短时间内反复派发，例如结论为「需修改」、等开发槽修复的行）。
    原为 6 小时：被审行刚完成、审核行先跑了一次空转（幂等退出）时，要等 6 小时才再派，验收链整段停住（如 CH-30）。"""
    since = (dt.datetime.now(dt.timezone.utc) - dt.timedelta(hours=hours)).strftime("%Y-%m-%dT%H:%M:%SZ")
    done = {}
    for page in range(1, 6):
        try:
            titles = json.loads(gh(f"repos/{REPO}/actions/workflows/subject-role-loop.yml/runs"
                                   f"?event=workflow_dispatch&status=completed&created=%3E%3D{since}&per_page=100&page={page}",
                                   "[.workflow_runs[].display_title]") or "[]")
        except RuntimeError:
            break
        for t in titles:
            m = RUN_NAME.match(t or "")
            if m:
                done.setdefault(m.group(1), set()).add(m.group(2))
        if len(titles) < 100:
            break
    return done


LIMIT_ISSUE = 23  # 限流标记统一写在 #23 正文（一次请求即可读到，见工作流「记录限流」步骤）


def last_limit_age():
    """#23 正文中的限流标记（由循环在遇到 429/额度不足时写入），返回距今分钟数；1 小时内无则 None。"""
    now = dt.datetime.now(dt.timezone.utc)
    try:
        body = gh(f"repos/{REPO}/issues/{LIMIT_ISSUE}", ".body") or ""
    except RuntimeError:
        return None
    best = None
    for ts in LIMIT_MARK.findall(body):
        try:
            t = dt.datetime.strptime(ts, "%Y-%m-%dT%H:%M:%SZ").replace(tzinfo=dt.timezone.utc)
        except ValueError:
            continue
        age = (now - t).total_seconds() / 60
        if age < 60 and (best is None or age < best):
            best = age
    return best


def main():
    key = sys.argv[1]
    do_dispatch = "--dispatch" in sys.argv
    self_run = sys.argv[sys.argv.index("--self-run") + 1] if "--self-run" in sys.argv else ""
    cap = int(os.environ.get("ACTIONS_CONCURRENCY_CAP") or 20)
    reg = json.load(open("docs/automation/subjects.json", encoding="utf-8"))["subjects"]
    subjects = [s for s in reg if s.get("enabled") and s.get("track", "dev") != "plan"]
    base = {s["key"]: int(s.get("review_slots", 1)) for s in subjects}
    if key not in base:
        print(json.dumps({"subject": key, "skip": "科目未开通"}, ensure_ascii=False))
        return
    from claimable import claimed_ids, load_rows, match_inflight, open_prs
    from review_dispatch import pending_rows
    rows, claimed = load_rows(), claimed_ids()
    # 已有开放 PR 回写的审核行（如「C-RV-03 状态回写」）不再派发
    inflight = match_inflight(open_prs(), list(rows))
    pending = {k: [r["id"] for r in pending_rows(k, rows, claimed) if r["id"] not in inflight] for k in base}
    active, queued, running = actions_state(self_run, cap)
    # 用户 2026-12-11：Claude 额度充足，不因 Claude 限流收槽，审核槽只受 Actions 并发约束
    age = None
    targets, mode = plan(base, pending, running, active, queued, cap, age)
    mine = running.get(key, set())
    recent = recent_rows().get(key, set())
    rows_to_send = pick_rows([r for r in pending[key] if r not in recent], mine, targets[key] - len(mine))
    result = {"subject": key, "mode": mode, "cap": cap, "active_jobs": active, "queued_jobs": queued,
              "ratelimit_age_min": None if age is None else round(age, 1),
              "targets": targets, "running": sorted(mine), "pending": len(pending[key]), "recent_skipped": sorted(recent & set(pending[key])), "dispatch": rows_to_send}
    print(json.dumps(result, ensure_ascii=False))
    if not do_dispatch:
        return
    for rid in rows_to_send:
        try:
            gh(f"repos/{REPO}/actions/workflows/subject-role-loop.yml/dispatches", method="POST",
               fields=("ref=main", f"inputs[subject]={key}", "inputs[mode]=review_rows", f"inputs[row]={rid}"))
            print(f"已派发审核槽：{rid}", file=sys.stderr)
        except RuntimeError as e:
            print(f"派发审核槽失败：{rid}（{e}）", file=sys.stderr)


if __name__ == "__main__":
    main()
