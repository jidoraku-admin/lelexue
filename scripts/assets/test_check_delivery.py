import tempfile
import unittest
from pathlib import Path

import check_delivery as c


class T(unittest.TestCase):
    def test_rules(self):
        with tempfile.TemporaryDirectory() as t:
            top = Path(t)
            (top / "a").mkdir()
            (top / "a" / "ok-1.svg").write_text("x")
            self.assertEqual(len(c.check(top)), 1)
            (top / "SOURCES.md").write_text("x")
            self.assertEqual(c.check(top), [])
            (top / "a" / "Bad Name.svg").write_text("x")
            self.assertEqual(len(c.check(top)), 1)
            (top / "a" / "big.png").write_bytes(b"0" * (150 * 1024 + 1))
            self.assertEqual(len(c.check(top)), 2)


if __name__ == "__main__":
    unittest.main()
