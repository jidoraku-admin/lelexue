import re
"""列出依赖已全部完成、尚未有人执行的审核/验收行（审核泳道派发用，见决定 0063）。

用法：python3 scripts/wbs/review_dispatch.py <学科键，如 shared>
输出 JSON 数组：[{"id", "title", "lane", "status"}]。
不改变认领队列（claimable.py 仍排除审核行）。
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from claimable import (claimed_ids, dep_done, dep_ids, effective_done, load_rows,  # noqa: E402
                       num_deps, num_index, start_decisions, start_gate_blocked, claim_gates)


def is_review(r, rid):
    # 审核/验收行；以及标注「未定稿」的开发行（定稿由审核泳道完成，决定 0063）
    # 泳道写「总监泳道」「总监-C」的行（英语 WBS 的审核/验收行）claimable.py 不认领，这里必须派发，否则两边都不管
    # 英语 EN-T-167 等审核行负责人写「英语」、行号无 RV，只能靠标题「产出审核」识别
    return ("RV" in rid or "产出审核" in r.get("title", "") or "审核" in r["lane"] or "总监" in r["lane"] or "总监" in r.get("owner", "")
            or "未定稿" in r["status"] or "待总监定稿" in r["status"]
            # 与 claimable.py 一致：英语行负责写「英语」、行号无 RV 的审核/定稿行（如 EN-T-231「设计定稿」，二级功能「审核」）
            # claimable.py 已排除，这里若不派发则两边都不管
            or (r.get("file", "").startswith("wbs-english") and "审核" in (r.get("title", "")[:30] + r.get("sec", ""))))


NON_DELIVERABLE = ("见明细", "汇总行", "已裁定", "上线前", "持续", "记载", "后续", "已定")


def review_target_rows(r, pre, rows):
    """「待审（<前置> 完成后当日处理）」的被审开发行。
    前置先按泳道号找（如「数学-08」）；找不到时按行号找（如「MA-12-b」「S-44-01」）；
    仍找不到（泳道号写错或为占位，如「数学-9001」「__NEW__」）时，取标题「<行号> 产出审核」中的行。"""
    # 排除审核行自己：S-43-50 等审核行与被审行同一泳道号（共通-115），否则把自己当被审行，永远等自己完成
    # 同泳道里不产出可审对象的行（汇总行「见明细」「汇总行」、已裁定不做、上线前/法务门槛、持续、记载、后续、仅定稿「已定」）
    # 及同泳道的其他审核/验收行不算被审行：它们永远不会变成「已完成」，审核行会因此永远不派发（MA-RV-04、C-RV-18、S-43-22 等）
    lane = [(k, v) for k, v in rows.items() if v["lane"].strip() == pre and "RV" not in k and v is not r]
    dev = [v for k, v in lane if not v["status"].startswith(NON_DELIVERABLE) and not is_review(v, k)]
    if dev:
        return dev
    if lane:
        # 同泳道只有不产出可审对象的行（泳道号常写成汇总行的泳道）：按标题「<行号> 产出审核」找被审行，找不到就不派发
        m = re.match(r"^\s*(\S+?)\s*产出审核", r.get("title", ""))
        if m and m.group(1) in rows and not rows[m.group(1)]["status"].startswith(NON_DELIVERABLE):
            return [rows[m.group(1)]]
        return []
    if pre in rows and "RV" not in pre:
        return [rows[pre]]
    m = re.match(r"^\s*(\S+?)\s*产出审核", r.get("title", ""))
    if m and m.group(1) in rows:
        return [rows[m.group(1)]]
    return []


def done_for(x, rid):
    """被审行对这一审核行而言是否已交付：已完成；或「进行中」且状态写明在等这一审核行（如 PH-2D「进行中（PR #2244；…待 PH-RV-66 定稿）」）。
    否则开发行等审核行定稿、审核行等开发行完成，两边互等，永远不派发。"""
    if effective_done(x):
        return True
    s = x["status"]
    if not s.startswith("进行中") or "退回" in s:
        return False
    # 写明在等本审核行，或泛称在等审核/验收结论（如 PH-117「进行中（PR #2251；…待总监验收）」与 PH-RV-74 互等）
    return (re.search(rf"待\s*{re.escape(rid)}(?![\w-])", s) is not None
            or re.search(r"待(审核泳道|总监验收|总监审核|验收结论|审核结论)", s) is not None)


def pending_rows(key, rows, claimed):
    """某科依赖已完成、尚无人执行的审核/验收行（供 review_slots.py 复用）。"""
    out = []
    idx = None
    started = set(start_decisions().get(key, {}))
    gates = claim_gates()
    for rid, r in rows.items():
        # 外部门槛登记（claim-gates.json）同样挡住审核行派发，门槛删除后恢复
        if rid in gates:
            continue
        if not r["file"].startswith(f"wbs-{key}"):
            continue
        if not is_review(r, rid) or effective_done(r) or rid in claimed:
            continue
        s = r["status"]
        pending_finalize = "待总监定稿" in s  # 进行中但仍待定稿的行（决定 0063，定稿由审核泳道完成）
        # 开发侧已交付、写明等审核泳道出结论的「进行中」验收行（如 C1-09「进行中（PR #2355；…待审核泳道出结论）」）：
        # 开发槽会把状态回写成「进行中」，若因此跳过，验收永远没人做
        if s.startswith("进行中") and re.search(r"待审核泳道|待总监验收|待验收结论", s) and "退回" not in s:
            pending_finalize = True
        if not pending_finalize:
            if s.startswith("进行中") or s.startswith("后续") or s.startswith("上线前"):
                continue
            if s.startswith("待审"):
                # 「待审（<泳道> 完成后当日处理）」：仅当前置泳道的开发行已完成才派发
                m = re.search(r"（([^（）\s]+?)\s*完成后", s)
                pre = m.group(1) if m else None
                if not pre:
                    continue
                dev_rows = review_target_rows(r, pre, rows)
                if not dev_rows or not all(done_for(x, rid) for x in dev_rows):
                    continue
            # 「可验收（…待总监验收）」：开发侧已交付、等审核泳道验收（C1-03-f 挡住化学 C1-09 第一单元全流程验收）
            elif not (s.startswith("已定") or s.startswith("未做") or s.startswith("未开始") or s.startswith("可验收")):
                continue
        # 状态写明「不影响验收」的行（如 S-17-e：标题注明上线开关待法务，验收本身可做）不因标题里的「法务」跳过
        if any(k in r["title"] + s for k in ("法务", "待确认", "上线前复核", "试玩")) and "不影响验收" not in s:
            continue
        # 受开工闸门约束的行（开工决定/单元闸门，决定 0056、0062）不派发，闸门打开前不定稿
        # 本科已开工的单元（docs/automation/start-decisions.json）解开对应的单元开工门槛
        if start_gate_blocked(r.get("dep", "") + s + r["title"], started):
            continue
        deps = dep_ids(r["dep"] + " " + s, rows)
        if not all(dep_done(t, rows)[0] or (t in rows and done_for(rows[t], rid)) for t in deps):
            continue
        # 数字式依赖（英语 WBS 的「3.3」「23.2」）：只看同一 WBS 文件中二级功能编号相同的行
        if idx is None:
            idx = num_index(rows)
        if not all(effective_done(rows[x]) for t in num_deps(r["dep"], idx)
                   for x in idx[t] if rows[x]["file"] == r["file"]):
            continue
        out.append({"id": rid, "title": r["title"], "lane": r["lane"], "status": s})
    return out


def main():
    key = sys.argv[1]
    print(json.dumps(pending_rows(key, load_rows(), claimed_ids()), ensure_ascii=False))


if __name__ == "__main__":
    main()
