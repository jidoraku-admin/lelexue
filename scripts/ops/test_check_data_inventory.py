import tempfile
import unittest
from pathlib import Path

import check_data_inventory as c

HEAD = "<!-- inventory:tables -->\n| 表 | s | m | c | u | p | r |\n| --- | --- | --- | --- | --- | --- | --- |\n"
TAIL = "<!-- /inventory:tables -->"


def row(t):
    return f"| {t} | identity | V1 | 内容 | 用途 | 是 | CFG |\n"


class T(unittest.TestCase):
    def sql(self, text):
        d = Path(tempfile.mkdtemp())
        f = d / "V1__x.sql"
        f.write_text(text)
        return [f]

    def test_ok(self):
        self.assertEqual(c.check(HEAD + row("a_b") + TAIL, self.sql("CREATE TABLE a_b (id INT);")), [])

    def test_missing_in_inventory(self):
        e = c.check(HEAD + row("a_b") + TAIL, self.sql("CREATE TABLE a_b (id INT);\nCREATE TABLE IF NOT EXISTS new_t (id INT);"))
        self.assertEqual(len(e), 1)
        self.assertIn("new_t", e[0])

    def test_extra_in_inventory(self):
        e = c.check(HEAD + row("a_b") + row("ghost") + TAIL, self.sql("CREATE TABLE a_b (id INT);"))
        self.assertIn("ghost", e[0])

    def test_real_repo(self):
        self.assertEqual(c.check(c.INVENTORY.read_text(encoding="utf-8"), c.MIGRATIONS), [])


if __name__ == "__main__":
    unittest.main()
