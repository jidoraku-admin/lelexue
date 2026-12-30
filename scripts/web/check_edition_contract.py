#!/usr/bin/env python3
"""教材版本数据层契约检查（S-54-a，docs/architecture/shared/textbook-edition-contract.md）。

用法：check_edition_contract.py [仓库根] [--strict]
- 数据检查：apps/<学科>/assets/editions.json 与各册 catalog.json（第 1 节）。
- 代码检查：apps/<学科>/lib 下写死版本、册别、单元名的字符串字面量（第 5 节 H1～H5）。
- 默认只报告，退出码 0；--strict 时有错误、命中或未迁移学科则退出码 1。
"""
import json
import re
import sys
from pathlib import Path

SUBJECTS = ("english", "math", "chinese", "physics", "chemistry")
EDITION_RE = re.compile(r"^[a-z][a-z0-9]{1,11}$")
VOLUME_RE = re.compile(r"^g\d{1,2}[ab]?$")
UNIT_RE = re.compile(r"^u\d{2}$")
LESSON_RE = re.compile(r"^l\d{2}$")

CODE_RULES = (
    ("H1", re.compile(r"""['"][^'"\n]*assets/(?:data|learn)/unit(?:\d+|\$)[^'"\n]*['"]""")),
    ("H1", re.compile(r"""['"]unit(?:\d+|\$\{?\w+\}?)\.json['"]""")),
    ("H2", re.compile(r"""['"](?:pep|rj|jt|rjb|bsd|sj)['"]""")),
    ("H3", re.compile(r"""['"]g\d{1,2}[ab]['"]""")),
    ("H4", re.compile(r"""['"]Unit\s*\d+""")),
    ("H5", re.compile(r"""['"][^'"\n]*(?:人教版|精通版|北师大版|苏教版|PEP)[^'"\n]*['"]""")),
    ("H5", re.compile(r"""['"][^'"\n]*[一二三四五六七八九]年级[上下]册[^'"\n]*['"]""")),
)


def _load(path: Path, errors: list, root: Path):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as e:
        errors.append(f"{path.relative_to(root).as_posix()}: 无法读取或解析（{e}）")
        return None


def check_data(root: Path, subject: str, errors: list) -> bool:
    """返回该学科是否已有 editions.json。"""
    assets = root / "apps" / subject / "assets"
    ed_path = assets / "editions.json"
    if not ed_path.is_file():
        return False
    rel = ed_path.relative_to(root).as_posix()
    data = _load(ed_path, errors, root)
    if not isinstance(data, dict):
        return True
    if data.get("subject") != subject:
        errors.append(f"{rel}: subject 应为 {subject}")
    published = set()
    for ed in data.get("editions", []):
        code = ed.get("code", "")
        if not EDITION_RE.match(code):
            errors.append(f"{rel}: 版本码不合规 {code!r}")
        for g in ed.get("grades", []):
            for v in g.get("volumes", []):
                vcode = v.get("code", "")
                if not VOLUME_RE.match(vcode):
                    errors.append(f"{rel}: 册码不合规 {vcode!r}")
                cat = assets / v.get("catalog", "")
                if not v.get("catalog") or not cat.is_file():
                    errors.append(f"{rel}: {code}/{vcode} 的 catalog 不存在 {v.get('catalog')!r}")
                else:
                    check_catalog(root, assets, cat, code, vcode, errors)
                if v.get("status") == "published":
                    published.add((code, vcode))
    pair = (data.get("defaultEdition"), data.get("defaultVolume"))
    if pair not in published:
        errors.append(f"{rel}: defaultEdition/defaultVolume {pair} 未指向 published 的册")
    return True


def check_catalog(root, assets, cat: Path, edition, volume, errors):
    rel = cat.relative_to(root).as_posix()
    data = _load(cat, errors, root)
    if not isinstance(data, dict):
        return
    if data.get("edition") != edition or data.get("volume") != volume:
        errors.append(f"{rel}: edition/volume 与 editions.json 或路径不一致")
    base = cat.parent

    def need(files, where):
        for key, p in (files or {}).items():
            if not (base / p).is_file():
                errors.append(f"{rel}: {where} files.{key} 指向不存在的文件 {p}")

    need(data.get("files"), "册级")
    seen_units = set()
    for u in data.get("units", []):
        uc = u.get("code", "")
        if not UNIT_RE.match(uc) or uc in seen_units:
            errors.append(f"{rel}: 单元码不合规或重复 {uc!r}")
        seen_units.add(uc)
        seen_lessons = set()
        for l in u.get("lessons", []):
            lc = l.get("code", "")
            if not LESSON_RE.match(lc) or lc in seen_lessons:
                errors.append(f"{rel}: {uc} 课码不合规或重复 {lc!r}")
            seen_lessons.add(lc)
            need(l.get("files"), f"{uc}/{lc}")


def check_code(root: Path, subject: str):
    hits = []
    lib = root / "apps" / subject / "lib"
    if not lib.is_dir():
        return hits
    for f in sorted(lib.rglob("*.dart")):
        for n, line in enumerate(f.read_text(encoding="utf-8").splitlines(), 1):
            if line.lstrip().startswith("//"):
                continue
            # 兼容旧进度的固定兜底常量：行内写 edition-contract: legacy 并说明原因，脚本放行。
            if "edition-contract: legacy" in line:
                continue
            for rule, pat in CODE_RULES:
                if pat.search(line):
                    hits.append((f.relative_to(root).as_posix(), n, rule, line.strip()[:100]))
                    break
    return hits


def run(root: Path):
    errors, hits, unmigrated = [], [], []
    for s in SUBJECTS:
        if not check_data(root, s, errors):
            unmigrated.append(s)
        hits += check_code(root, s)
    return errors, hits, unmigrated


def main(argv):
    args = [a for a in argv[1:] if not a.startswith("--")]
    strict = "--strict" in argv
    root = Path(args[0]) if args else Path(__file__).resolve().parents[2]
    errors, hits, unmigrated = run(root)
    for e in errors:
        print("数据错误:", e)
    for f, n, rule, text in hits:
        print(f"写死 {rule}: {f}:{n}: {text}")
    for s in unmigrated:
        print(f"未迁移: apps/{s}/assets/editions.json 不存在")
    print(f"汇总：数据错误 {len(errors)}，写死命中 {len(hits)}，未迁移学科 {len(unmigrated)}")
    if strict and (errors or hits or unmigrated):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
