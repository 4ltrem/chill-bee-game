"""Tests for label_check.py with fixtures in a temp dir. Run: python -I _tools/test_label_check.py"""
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import label_check as lc

CSV = "keys,en,fr\nfarm_sell,Sell,Vendre\nshop_title,Shop,Boutique\nmotor_name,Motor,Moteur\n"


def tree(csv_text=CSV, gd="", tscn=""):
    d = Path(tempfile.mkdtemp())
    (d / "scripts").mkdir()
    (d / "scenes").mkdir()
    (d / "journal.csv").write_text(csv_text, encoding="utf-8")
    (d / "scripts" / "a.gd").write_text(gd, encoding="utf-8")
    (d / "scenes" / "m.tscn").write_text(tscn, encoding="utf-8")
    return d


def run(d, expected=CSV):
    return lc.check(d / "journal.csv", expected, d / "scripts", d / "scenes")


class T(unittest.TestCase):
    def test_clean(self):
        d = tree(gd='var a = tr("farm_sell")\nvar b = tr(KEYS[id])\nvar c = "shop_desc_" + id\nvar d = tr("JOURNAL_%s_TITLE" % x)\n# tr("nope_here")\n',
                 tscn='[node]\ntext = "shop_title"\ntext = "1"\ntext = "Hello"\n')
        self.assertEqual(run(d), [])

    def test_csv_mismatch(self):
        d = tree(csv_text=CSV + "extra_key,a,b\n")
        out = run(d)
        self.assertEqual(len(out), 1)
        self.assertIn("extra_key", out[0])

    def test_missing_tr_key(self):
        d = tree(gd='x = tr("brand_new_key")\ny = TranslationServer.translate("other_new")\n')
        out = run(d)
        self.assertTrue(any("brand_new_key" in o for o in out))
        self.assertTrue(any("other_new" in o for o in out))

    def test_scene_key(self):
        d = tree(tscn='text = "ghost_label"\n')
        self.assertTrue(any("ghost_label" in o for o in run(d)))

    def test_name_keys_dict(self):
        d = tree(gd='const NAME_KEYS: Dictionary = {\n\t"a": "motor_name",\n\t"b": "lost_name",\n}\n')
        out = run(d)
        self.assertEqual(len(out), 1)
        self.assertIn("lost_name", out[0])

    def test_single_line_keys_dict_does_not_swallow_next_dict(self):
        d = tree(gd='const LANG_KEYS: Dictionary = {"A": "motor_name"}\nconst ROWS = {\n\t"bus": "SFX",\n}\n')
        self.assertEqual(run(d), [])


if __name__ == "__main__":
    unittest.main()
