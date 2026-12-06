#!/usr/bin/env python3
"""按行 ID 合并 WBS 表格冲突（只处理处于冲突状态的文件）。

用法（在 git merge 冲突状态下，于仓库根目录执行）：
    python3 scripts/wbs/rowmerge.py docs/planning/wbs-physics.md [...]

规则：
- 以 theirs（main）为底稿；base→ours（PR 分支）改动过的行，用 ours 覆盖。
- ours 新增的行（base 与 theirs 都没有）插到它在 ours 中前一行之后。
- 两边都改了同一行、且结果不同：取 theirs（main），并打印提示，交由作者确认。
- 非表格行：取 theirs。
- 解决后仍有冲突标记（非表格冲突）则返回非零，不写 git add。
"""
import re, subprocess, sys

ROW = re.compile(r'^\| ([A-Za-z0-9一-鿿][^|]*?) \|')

def show(stage, path):
    r = subprocess.run(['git', 'show', f':{stage}:{path}'], capture_output=True, text=True)
    return r.stdout.split('\n') if r.returncode == 0 else []

def row_id(line):
    m = ROW.match(line)
    return m.group(1).strip() if m and not set(m.group(1).strip()) <= set('-: ') else None

def index(lines):
    d = {}
    for i, l in enumerate(lines):
        rid = row_id(l)
        if rid and rid not in d:
            d[rid] = (i, l)
    return d

def merge(path):
    base, ours, theirs = show(1, path), show(2, path), show(3, path)
    if not theirs:
        return None, ['无法读取 theirs']
    bi, oi, ti = index(base), index(ours), index(theirs)
    notes = []
    out = list(theirs)
    # 1) PR 改过的行：覆盖 main 上同 ID 的行
    for rid, (oidx, oline) in oi.items():
        b = bi.get(rid)
        base_line = b[1] if b else None
        if base_line == oline:
            continue  # PR 没改这一行
        if rid in ti:
            tidx, tline = ti[rid]
            if base_line is not None and tline != base_line:
                notes.append(f'两边都改了 {rid}，取 main')
                continue
            out[tidx] = oline
        else:
            notes.append(f'{rid} 在 main 上已删除，PR 仍有改动，保留 PR 行')
            # 插到 ours 中前一个表格行之后（找不到则追加）
            prev = None
            for j in range(oidx - 1, -1, -1):
                pid = row_id(ours[j])
                if pid and pid in ti:
                    prev = ti[pid][0]
                    break
            if prev is None:
                out.append(oline)
            else:
                out.insert(prev + 1, oline)
    # 2) PR 新增的行（base 与 theirs 都没有）
    for rid, (oidx, oline) in oi.items():
        if rid in bi or rid in ti:
            continue
        if oline in out:
            continue
        prev = None
        for j in range(oidx - 1, -1, -1):
            pid = row_id(ours[j])
            if pid and pid in ti:
                prev = ti[pid][0]
                break
        notes.append(f'新增行 {rid}')
        if prev is None:
            out.append(oline)
        else:
            out.insert(prev + 1, oline)
    text = '\n'.join(out)
    if '<<<<<<<' in text or '>>>>>>>' in text:
        return None, notes + ['残留冲突标记，需人工处理']
    return text, notes

def main(paths):
    rc = 0
    for p in paths:
        text, notes = merge(p)
        for n in notes:
            print(f'{p}: {n}')
        if text is None:
            rc = 1
            continue
        with open(p, 'w', encoding='utf-8') as f:
            f.write(text)
        subprocess.run(['git', 'add', p], check=True)
        print(f'{p}: 已解决并 git add')
    return rc

if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
