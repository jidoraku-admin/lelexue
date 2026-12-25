"""WBS 行号不得重复：多个规划 PR 同时新增行时，合并后同一行号出现两次会让认领与依赖错乱。
合并冲突不会提示这种情况（两处新增在不同位置），所以用测试兜底。"""
import glob
import os
import re
import unittest
from collections import defaultdict

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
# 历史上已存在的重复，不在此处新增；只拦新增。
LEGACY_DUPLICATES = {'MA-RV-42', 'PH-RV-44', 'PH-RV-45'}


class UniqueRowIds(unittest.TestCase):
    def test_row_ids_unique_across_wbs(self):
        seen = defaultdict(list)
        for path in sorted(glob.glob(os.path.join(ROOT, 'docs/planning/wbs-*.md'))):
            for no, line in enumerate(open(path, encoding='utf-8'), 1):
                if not line.startswith('| '):
                    continue
                rid = line.split('|')[1].strip()
                if re.fullmatch(r'[A-Z][A-Za-z0-9]*(-[A-Za-z0-9]+)+', rid):
                    seen[rid].append('%s:%d' % (os.path.basename(path), no))
        dup = {k: v for k, v in seen.items() if len(v) > 1 and k not in LEGACY_DUPLICATES}
        self.assertEqual({}, dup, '行号重复（后来的规划 PR 请改号）：%s' % dup)


class NoOrphanRows(unittest.TestCase):
    """WBS 行必须在带「编号」表头的表里。把新行追加到文件末尾（落在正文章节之后）时，
    scripts/wbs/claimable.py 按表头解析认不到，这些行永远没人认领（2026-12-25 一晚上批量行因此被漏掉）。
    新行要插在主表最后一行之后，不要放在文件末尾。"""

    def test_no_wbs_rows_outside_tables_with_header(self):
        bad = []
        for path in sorted(glob.glob(os.path.join(ROOT, 'docs/planning/wbs-*.md'))):
            hdr = None
            for no, line in enumerate(open(path, encoding='utf-8'), 1):
                if not line.startswith('|'):
                    hdr = None
                    continue
                cells = [c.strip() for c in line.strip().strip('|').split('|')]
                if cells and cells[0] == '编号':
                    hdr = cells
                    continue
                if hdr is None and re.fullmatch(r'[A-Z][A-Za-z0-9]*(-[A-Za-z0-9]+)+', cells[0] or '') and len(cells) >= 10:
                    bad.append('%s:%d %s' % (os.path.basename(path), no, cells[0]))
        self.assertEqual([], bad, '这些 WBS 行不在带「编号」表头的表里，循环认领不到。请把它们移到主表最后一行之后（不要追加到文件末尾）：%s' % bad[:20])


if __name__ == '__main__':
    unittest.main()
