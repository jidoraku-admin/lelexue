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


if __name__ == '__main__':
    unittest.main()
