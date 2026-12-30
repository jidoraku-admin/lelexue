#!/usr/bin/env python3
"""知识点编码映射检查（五科共用，S-83-a）。

映射文件：docs/data/<subject>-<edition>-kp-idmap.json
  {"subject":"english","edition":"pep-g3a","map":[{"mapId":"en.g3a.u01.a.hello-hi","serviceId":"english.g3.v1.u01.k001","class":"A"}]}
规则：①mapId、serviceId 各自唯一（一对一，核心点不合并）；②serviceId 符合
<subject>.g<N>.v<N>.u<NN>.k<NNN>；③同单元内 k 序号不重复；④--kpmap 时 kp-map 里每个点都有映射；⑤--runtime <各科 assets 副本> 时与 docs/data 文件逐字节一致（App 运行时读不到 docs/data，读副本）。
用法：python3 scripts/kpmap/check_kp_idmap.py docs/data/english-pep-g3a-kp-idmap.json [--kpmap docs/data/xxx-lesson-kp-map.json] [--runtime apps/<科>/assets/.../kp-idmap.json]
"""
import json, re, sys

def kp_ids(subject, d):
    ids = []
    if subject == "english":
        for u in d["units"]:
            for p in u["parts"]:
                ids += [x["id"] for x in p.get("points", [])]
        ids += [x["id"] for x in d.get("backMatter", [])]
    elif subject == "math":
        for u in d["units"]:
            for l in u["lessons"]:
                ids += [x["kp"] for x in l.get("points", [])]
    elif subject == "physics":
        for c in d["chapters"]:
            for l in c["lessons"]:
                ids += [x["ref"] for x in l.get("points", [])]
    elif subject == "chemistry":
        for l in d["lessons"]:
            ids += [k["id"] for k in l["kps"]]
    elif subject == "chinese":
        import pathlib
        sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
        import chinese_kp
        ids = [p[0] for p in chinese_kp.points()]
    else:
        raise SystemExit(f"{subject} 的 kp-map 暂无点编码，须先给每个点编码再检查")
    return ids

def main(argv):
    path = argv[1]
    m = json.load(open(path, encoding="utf-8"))
    sub = m["subject"]
    pat = re.compile(rf"^{sub}\.g\d+\.v\d+\.u\d{{2}}\.k\d{{3}}$")
    errs, seen_m, seen_s = [], {}, {}
    for e in m["map"]:
        a, b = e["mapId"], e["serviceId"]
        if not pat.match(b): errs.append(f"serviceId 格式不对：{b}")
        if a in seen_m: errs.append(f"mapId 重复：{a}")
        if b in seen_s: errs.append(f"serviceId 重复（多点合并到同一编码）：{b} ← {seen_s[b]}、{a}")
        seen_m[a] = b; seen_s[b] = a
    if "--kpmap" in argv:
        d = json.load(open(argv[argv.index("--kpmap") + 1], encoding="utf-8"))
        miss = [i for i in kp_ids(sub, d) if i not in seen_m]
        extra = [i for i in seen_m if i not in set(kp_ids(sub, d))]
        errs += [f"kp-map 点没有映射：{i}" for i in miss] + [f"映射指向 kp-map 里没有的点：{i}" for i in extra]
    if "--runtime" in argv:
        rt = argv[argv.index("--runtime") + 1]
        if open(rt, "rb").read() != open(path, "rb").read():
            errs.append(f"运行时副本与 {path} 不一致：{rt}")
    print("\n".join(errs) if errs else f"OK：{len(m['map'])} 条一对一")
    return 1 if errs else 0

if __name__ == "__main__":
    sys.exit(main(sys.argv))
