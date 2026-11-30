"""Check that the documented PEMOB entry points remain discoverable."""
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class LayoutTest(unittest.TestCase):
    def test_documented_entry_points_exist(self):
        paths = (
            "data/harmonized/pemob_harmonizada_2026.csv",
            "data/harmonized/pemob_metro_harmonizada_2026.csv",
            "data/dataverse_draft/codebook.csv",
            "data/dictionaries/README.md",
            "review/dashboard/pemob_indicator_review.xlsx",
            "review/dashboard/build_indicator_review.R",
            "review/dashboard/format_indicator_review.py",
        )
        readme = (ROOT / "README.md").read_text()
        for name in paths:
            with self.subTest(path=name):
                self.assertTrue((ROOT / name).is_file())
                self.assertIn(name, readme)

    def test_data_root_contains_only_navigation(self):
        self.assertEqual(
            sorted(path.name for path in (ROOT / "data").iterdir()
                   if path.is_file() and not path.name.startswith(".")),
            ["README.md"],
        )


if __name__ == "__main__":
    unittest.main()
