#!/usr/bin/env python3
"""按实际状态计算某科目本轮可认领的 WBS 行（只读，不改任何文件）。

用法：python3 scripts/wbs/claimable.py <科目文件前缀，如 math|shared> [--json]
依赖以 GH_TOKEN 查询 PR 实际状态：状态列里写「PR #N」且该 PR 已合并，视为完成。
可认领 = 状态为「未开始/未做」、非审核行、且全部依赖（表内可识别的）已完成。
输出：可认领行（ID、功能、依赖）与阻塞行（首个未满足的依赖），便于判断空转原因。
"""
import glob, json, os, re, subprocess, sys

REPO = os.environ.get("GITHUB_REPOSITORY", "jidoraku-admin/lelexue")
PR_REF = re.compile(r"PR #(\d+)")
TOKEN = re.compile(r"[A-Za-z]+[0-9]*(?:-[A-Za-z0-9]+)+")
_pr_cache = {}


def pr_merged(n):
    if n not in _pr_cache:
        out = subprocess.run(["gh", "api", f"repos/{REPO}/pulls/{n}", "--jq", ".merged"],
                             capture_output=True, text=True)
        _pr_cache[n] = out.stdout.strip() == "true"
    return _pr_cache[n]


CLAIM_TITLE = re.compile(r"[（(]([A-Za-z][A-Za-z0-9]*(?:-[A-Za-z0-9]+)+)[，,）)]")


def claim_gates():
    path = "docs/automation/claim-gates.json"
    if not os.path.exists(path):
        return {}
    data = json.load(open(path, encoding="utf-8"))
    return {k: v for k, v in data.items() if not k.startswith("_")}


UNIT_GATE = re.compile(r"第([一二三四五六七八九十]+)单元开工决定")
# 这些门槛不是单元开工决定能解开的：仍一律阻塞
HARD_GATES = ("0030 第 5 条", "S-20、S-21 为后续", "冻结", "待总监裁定")


def start_decisions():
    """docs/automation/start-decisions.json：各科已由总监做出开工决定的单元（{科目: {"第二单元": "依据"}}）。"""
    path = "docs/automation/start-decisions.json"
    if not os.path.exists(path):
        return {}
    data = json.load(open(path, encoding="utf-8"))
    return {k: v for k, v in data.items() if not k.startswith("_")}


def start_gate_blocked(text, started_units):
    """开工门槛是否仍阻塞本行。text 为依赖列与状态列；started_units 为本科已开工单元（如 {"第二单元"}）。
    没有开工门槛 → False；门槛里提到的「第X单元开工决定」全部已开工且没有硬门槛 → False；否则 True。"""
    if not re.search(r"开工(条件|决定)", text):
        return False
    if any(k in text for k in HARD_GATES):
        return True
    units = {f"第{u}单元" for u in UNIT_GATE.findall(text)}
    return not units or not units <= set(started_units)


# 认领 issue 只在 6 小时内有更新时占位：一轮工作 10～30 分钟；原为 72 小时，
# S-20 只做完规则引擎，认领 issue #2307 一直开着，渲染组件 15 小时没人接，挡着数学、化学、物理多行
CLAIM_HOURS = 6


def claimed_ids():
    """标题带 WBS 编号（如「（CH-15-a）」）的 issue/PR 视为该行已被认领或已产出，不再认领。"""
    # 只计入仍在进行的 issue，或已合并的 PR；已关闭未合并的旧认领不再占位
    # 已关闭的旧认领不占位；仍开着但 72 小时内无更新的 issue 视为僵尸认领，不再占位（否则会永久锁住该行）
    import datetime as _dt
    cutoff = (_dt.datetime.now(_dt.timezone.utc) - _dt.timedelta(hours=CLAIM_HOURS)).strftime("%Y-%m-%dT%H:%M:%SZ")
    # 只取开放且 72 小时内有更新的（since 按 updated_at 过滤），不再翻全部历史 issue：
    # 原来 state=all 每次约 20 页请求，多槽并发时会耗尽仓库 GITHUB_TOKEN 的每小时额度（2026-12-11 PR 检查因此报限流）
    out = subprocess.run(["gh", "api", "--paginate", f"repos/{REPO}/issues?state=open&since={cutoff}&per_page=100",
                          "--jq", ".[] | select((.state == \"open\" and .updated_at >= \"" + cutoff + "\")) | "
                          "[.created_at, .title] | @tsv"],
                         capture_output=True, text=True)
    issues = []
    for line in out.stdout.splitlines():
        created, _, title = line.partition("\t")
        issues.append((created, title))
    return active_claims(issues, recent_merged())


def active_claims(issues, merged):
    """认领 issue 开着时占位；但该行在 issue 创建之后已有合并的 PR（标题带行号），认领视为已兑现，不再占位。
    否则槽开的认领 issue 在 PR 合并后不关，会让「进行中」的多 PR 行（R2～R11 逐个交付）几个小时没人接（2026-12-22 EN-T-319）。
    issues：[(created_at, title)]；merged：{行号: 最近一次合并时间}，ISO 字符串可直接比较。"""
    ids = set()
    for created, title in issues:
        for rid in CLAIM_TITLE.findall(title):
            if merged.get(rid, "") > created:
                continue
            ids.add(rid)
    return ids


def recent_merged():
    """最近合并的 PR（一次请求，按更新时间倒序 100 条）里标题写着的行号 → 合并时间。接口失败返回空表（退回原行为）。"""
    out = subprocess.run(["gh", "api", f"repos/{REPO}/pulls?state=closed&sort=updated&direction=desc&per_page=100",
                          "--jq", ".[] | select(.merged_at != null) | [.merged_at, .title] | @tsv"],
                         capture_output=True, text=True)
    merged = {}
    for line in out.stdout.splitlines():
        at, _, title = line.partition("\t")
        for rid in ROW_IN_TITLE.findall(title):
            if at > merged.get(rid, ""):
                merged[rid] = at
    return merged


ROW_IN_TITLE = re.compile(r"(?<![A-Za-z0-9])([A-Za-z][A-Za-z0-9]*(?:-[A-Za-z0-9]+)+)(?![A-Za-z0-9])")


def open_prs():
    """开放 PR 的编号、标题与分支（一次请求）。接口失败时返回空表，不阻塞认领。"""
    out = subprocess.run(["gh", "api", f"repos/{REPO}/pulls?state=open&per_page=100",
                          "--jq", "[.[] | {number, title, ref: .head.ref}]"],
                         capture_output=True, text=True)
    try:
        return json.loads(out.stdout or "[]")
    except ValueError:
        return []


def match_inflight(prs, row_ids):
    """决定 0074 第 1 条：标题或分支名写着某行编号的开放 PR，视为该行在途，不再认领（避免同一行两份产出）。
    返回 {行号: PR 号}。编号前后不能紧贴字母或数字（EN-T-01 不匹配 EN-T-018）。"""
    hit = {}
    for rid in row_ids:
        pat = re.compile(r"(?<![A-Za-z0-9])" + re.escape(rid) + r"(?![A-Za-z0-9])")
        for p in prs:
            if pat.search(p.get("title", "")) or pat.search(p.get("ref", "")):
                hit[rid] = p["number"]
                break
    return hit


def load_rows():
    rows = {}
    for f in sorted(glob.glob("docs/planning/wbs-*.md")):
        hdr = None
        for line in open(f, encoding="utf-8"):
            if not line.startswith("|"):
                hdr = None
                continue
            cells = [c.strip() for c in line.strip().strip("|").split("|")]
            if cells and cells[0] == "编号":
                hdr = cells
                continue
            if not hdr or set(cells[0]) <= set("-: ") or len(cells) < len(hdr):
                continue
            d = dict(zip(hdr, cells))
            rid = d.get("编号", "")
            if not rid or "状态" not in d or "依赖" not in d:
                continue
            rows[rid] = {"file": os.path.basename(f), "status": d["状态"], "dep": d["依赖"],
                         "lane": d.get("泳道", ""), "title": d.get("三级功能") or d.get("二级功能", ""),
                         "owner": d.get("负责", ""), "start": d.get("开始", ""), "end": d.get("结束", ""),
                         "sec": d.get("二级功能", "")}
    return rows


def effective_done(row):
    s = row["status"]
    # 「已合并（#314）」「已合并（核验）」是早期英语行的完成写法（EN-T-050 即 9.1 因此挡住 EN-T-043、EN-T-020）
    if s.startswith("已完成") or s.startswith("已合并"):
        return True
    # 「进行中」是部分完成（CLAUDE.md WBS 状态规则），即使引用的 PR 已合并也不算完成
    if s.startswith("进行中"):
        return False
    # 「未开始/未做」即使写了已合并的 PR（如「未开始（PR #1333 进行中）」「未开始（PR #1534 已改，待复核）」）也不算完成，
    # 否则复核/验收永远不派发，下游却按已完成往下走（S-09-h、EN-T-012 曾因此停住）
    if s.startswith("未开始") or s.startswith("未做"):
        return False
    # 「可验收（C1-03-e 已完成 PR #1457；待总监验收）」：引用的是前置行的 PR，本行验收还没做（C1-09 因此被判依赖未完成）
    if s.startswith("可验收"):
        return False
    m = PR_REF.search(s)
    return bool(m) and pr_merged(m.group(1))


NUM = re.compile(r"\d+\.\d+[a-z]?")
SEC_NUM = re.compile(r"^(\d+\.\d+[a-z]?)\s")


def num_index(rows):
    idx = {}
    for rid, r in rows.items():
        m = SEC_NUM.match(r.get("sec", "") + " ")
        if m:
            idx.setdefault(m.group(1), []).append(rid)
    return idx


SUCC = re.compile(r"[（(]后继[^）)]*[）)]")


def dep_ids(dep, rows):
    """只取依赖；「（后继：…）」是后续行，不是本行依赖，不参与判断。"""
    found = []
    dep = SUCC.sub("", dep)
    for t in TOKEN.findall(dep):
        # 决定 0052 第 6 条：S-41 美术门槛为下一期后续，不作为本期学科行依赖
        if t.startswith("S-41"):
            continue
        if t in rows or any(k.startswith(t + "-") for k in rows):
            found.append(t)
    return found


def subject_of(row):
    """由泳道前缀（如「英语-02」→「英语」）判定学科；无泳道时返回空串。"""
    lane = str(row.get("lane", ""))
    return lane.split("-", 1)[0] if "-" in lane else ""


def num_deps(dep, idx):
    """数字式依赖（如「1.7」「3.2」）映射到二级功能编号相同的行。"""
    return [t for t in NUM.findall(dep) if t in idx]


def dep_done(t, rows):
    members = [r for k, r in rows.items() if k == t or k.startswith(t + "-")]
    return bool(members) and all(effective_done(r) for r in members), members


def main():
    prefix = sys.argv[1]
    as_json = "--json" in sys.argv
    rows = load_rows()
    claimed = claimed_ids()
    gates = claim_gates()
    started = set(start_decisions().get(prefix, {}))
    idx = num_index(rows)
    inflight = match_inflight(open_prs(), [k for k, v in rows.items() if v["file"].startswith(f"wbs-{prefix}")])
    claim, blocked = [], []
    for rid, r in rows.items():
        if not r["file"].startswith(f"wbs-{prefix}"):
            continue
        if "RV" in rid or "审核" in r["lane"] or effective_done(r):
            continue
        if rid in claimed:
            continue
        # 决定 0074：本行已有在途 PR 时不再认领；其他不冲突的行照常认领（科目不因在途 PR 整科停等）
        if rid in inflight:
            blocked.append({"id": rid, "waiting_for": f"在途 PR #{inflight[rid]}"})
            continue
        # 英语「产出审核」行（题目审核、审核合并 #N 等）由审核泳道执行，不进入开发认领队列（S-44-02）
        if r["file"].startswith("wbs-english") and "审核" in (r["title"][:30] + r["sec"]):
            continue
        if rid in gates:
            blocked.append({"id": rid, "waiting_for": "外部门槛：" + gates[rid]})
            continue
        # 总监负责或持续/上线后的行不由学科泳道认领
        owners = [x.strip() for x in re.split(r"[、,，/；;]", r["owner"]) if x.strip()]
        director_only = bool(owners) and all("总监" in x for x in owners)
        if director_only or "总监" in r["lane"] or re.search(r"持续|上线后", r["start"] + r["end"]):
            continue
        # 可认领 = 未开始/未做，或已定且写明「可开工」（总监定稿后等待依赖）
        # 进行中（部分完成）的行若尚未被认领，也须进入队列，否则剩余工作永远没人接
        if not (r["status"].startswith("未开始") or r["status"].startswith("未做")
                or r["status"].startswith("进行中")
                or ("已定" in r["status"] and "可开工" in r["status"])):
            continue
        gate_text = r["dep"] + r["status"]
        if start_gate_blocked(gate_text, started):
            blocked.append({"id": rid, "waiting_for": "开工决定（总监）"})
            continue
        # 单元已开工、但本行仍未定稿：先由审核泳道定稿（review_dispatch 派发），开发槽不认领（硬性规则 1）
        if re.search(r"开工(条件|决定)", gate_text) and ("未定稿" in r["status"] or "待总监定稿" in r["status"]):
            blocked.append({"id": rid, "waiting_for": "定稿（审核泳道）"})
            continue
        unmet = None
        for t in dep_ids(r["dep"] + " " + r["status"], rows):
            ok, _ = dep_done(t, rows)
            if not ok:
                unmet = t
                break
        if unmet is None:
            for t in num_deps(r["dep"], idx):
                # 数字式依赖只指向同一学科的二级功能行，避免英语「3.1」误匹配数学「3.1 验收」。
                same = [x for x in idx[t] if subject_of(rows[x]) == subject_of(r)]
                if not all(effective_done(rows[x]) for x in same):
                    unmet = t
                    break
        if unmet is None:
            claim.append({"id": rid, "title": r["title"][:40], "dep": r["dep"][:60]})
        else:
            blocked.append({"id": rid, "waiting_for": unmet})
    # 状态规范检查：被依赖的行若写「已定」却没有「可开工」，认领脚本会把它当成未完成。
    # 决定型定稿应写「已完成（定稿，决定号）」；开发型应写「已定（…可开工）」。输出到 stderr，不影响 JSON。
    for b in blocked:
        t = b.get("waiting_for", "")
        if not isinstance(t, str) or not t or t.startswith(("外部门槛", "开工决定", "在途 PR", "定稿")):
            continue
        for mid, m in rows.items():
            if not (mid == t or mid.startswith(t + "-")):
                continue
            st = m["status"]
            if st.startswith("已定") and "可开工" not in st and not effective_done(m):
                print(f"[状态规范] {mid} 被 {b['id']} 依赖，但状态为「{st[:30]}」。"
                      f"决定型定稿请写「已完成（定稿，决定号）」，开发型请写「已定（…可开工）」。",
                      file=sys.stderr)
    if as_json:
        print(json.dumps({"claimable": claim, "blocked": blocked}, ensure_ascii=False))
        return
    print(f"可认领 {len(claim)} 行：" + " ".join(c["id"] for c in claim))
    for c in claim:
        print(f"  {c['id']} | {c['title']} | 依赖：{c['dep']}")
    print(f"阻塞 {len(blocked)} 行（首个未满足依赖）：")
    for b in blocked[:40]:
        print(f"  {b['id']} 等 {b['waiting_for']}")


if __name__ == "__main__":
    main()
