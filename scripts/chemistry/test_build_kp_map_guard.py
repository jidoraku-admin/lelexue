import subprocess, sys, unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TARGET = ROOT / "docs/data/chemistry-g9a-kp-map.json"


class BuildKpMapGuard(unittest.TestCase):
    def test_refuses_to_overwrite_enriched_file(self):
        before = TARGET.read_bytes()
        r = subprocess.run([sys.executable, str(ROOT / "scripts/chemistry/build_kp_map.py")],
                           capture_output=True, text=True)
        self.assertEqual(r.returncode, 1, r.stdout + r.stderr)
        self.assertIn("--force", r.stderr)
        self.assertEqual(TARGET.read_bytes(), before)


if __name__ == "__main__":
    unittest.main()
