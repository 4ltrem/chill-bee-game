"""Tests for taste_judge.py with a fake agent and a temp calibration CSV. Run: python -I _tools/py_tests.py --only test_taste_judge"""
import csv
import json
import sys
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import taste_judge as tj  # noqa: E402

HEADER = "| # | DECIDE or ESCALATE | pick | rules | domain | why |\n|---|---|---|---|---|---|\n"
FRAMES = {"question": "Frames on the rack view: which size?", "options": ["bigger frames", "full rack"]}


def reply(*rows):
    return HEADER + "".join(f"| {i} | {' | '.join(r)} |\n" for i, r in enumerate(rows, 1))


class Base(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.csv = Path(self.tmp.name) / "cal.csv"

    def tearDown(self):
        self.tmp.cleanup()

    def judge(self, rows, text):
        seen = []

        def fake(prompt):
            seen.append(prompt)
            return text
        out = tj.judge(rows, "ctx", "test-run", call=fake, path=self.csv)
        self.assertEqual(len(seen), 1)
        self.assertNotIn(str(tj.CALIBRATION), str(self.csv))
        return out


class TasteFile(unittest.TestCase):
    def test_ids_and_levels_parse_from_taste_md(self):
        ids = tj.rule_ids()
        for rid in ("P1", "TB2", "U3", "F5", "T1", "A1"):
            self.assertIn(rid, ids)
        self.assertEqual(tj.domain_levels(), {"visual": 1, "ui": 1, "feel": 1, "text": 1})


class Judge(Base):
    def test_decide_kept(self):
        out = self.judge([FRAMES], reply(["DECIDE", "bigger frames", "TB1", "ui", "bigger wins"]))
        self.assertEqual(out[0]["verdict"], "DECIDE", out[0])
        self.assertEqual(out[0]["rules"], ["TB1"])

    def test_letter_and_value_picks_kept(self):
        rows = [FRAMES, {"question": "Hint bubble offset?", "options": []}]
        out = self.judge(rows, reply(["DECIDE", "A", "TB1", "ui", "x"], ["DECIDE", "12 px", "U9", "ui", "x"]))
        self.assertEqual([r["verdict"] for r in out], ["DECIDE", "DECIDE"], out)

    def test_no_rule_escalates(self):
        out = self.judge([FRAMES], reply(["DECIDE", "bigger frames", "-", "ui", "x"]))
        self.assertEqual(out[0]["verdict"], "ESCALATE")
        self.assertIn("no rule", out[0]["guard"])

    def test_unknown_rule_escalates(self):
        out = self.judge([FRAMES], reply(["DECIDE", "bigger frames", "TB1, Z9", "ui", "x"]))
        self.assertEqual(out[0]["verdict"], "ESCALATE")
        self.assertIn("Z9", out[0]["guard"])

    def test_unknown_domain_escalates(self):
        out = self.judge([FRAMES], reply(["DECIDE", "bigger frames", "TB1", "money", "x"]))
        self.assertEqual(out[0]["verdict"], "ESCALATE")

    def test_domain_level_zero_escalates(self):
        v = tj.parse_verdict(reply(["DECIDE", "bigger frames", "TB1", "ui", "x"]), 1)[0]
        g = tj.guard(v, FRAMES, ids=tj.rule_ids(), levels={"visual": 1, "ui": 0, "feel": 1, "text": 1})
        self.assertEqual(g["verdict"], "ESCALATE")
        self.assertIn("level 0", g["guard"])
        self.assertEqual(tj.guard(v, FRAMES, levels={"ui": 1})["verdict"], "DECIDE")

    def test_each_never_pattern_escalates(self):
        cases = {
            "palette token": "Which palette colour for the crate?",
            "rule change": "Should we change the rule on icon labels?",
            "spec approval": "Can we approve the spec for 0.5?",
            "GDD": "Add this to the GDD?",
            "itch": "Upload the build to itch?",
            "name": "What name for the new biome?",
            "audio pick": "Which sfx for the truck start?",
            "economy number": "What price for the second hive?",
            "spec Stop": "**Stop:** the designer picks the crate colour",
            "new feature": "Add a new feature for rain?",
        }
        self.assertEqual(set(cases), {name for name, _ in tj.NEVER_PATTERNS})
        v = {"n": 1, "verdict": "DECIDE", "pick": "A", "rules": ["TB1"], "domain": "ui", "why": "x"}
        for name, q in cases.items():
            g = tj.guard(v, {"question": q, "options": ["one", "two"]})
            self.assertEqual(g["verdict"], "ESCALATE", name)
            self.assertIn(name, g["guard"], name)

    def test_pick_not_quoting_an_option_escalates(self):
        out = self.judge([FRAMES], reply(["DECIDE", "something in between", "TB1", "ui", "x"]))
        self.assertEqual(out[0]["verdict"], "ESCALATE")
        self.assertIn("quotes no", out[0]["guard"])

    def test_malformed_reply_all_escalate(self):
        rows = [FRAMES, FRAMES]
        out = self.judge(rows, "I think bigger frames, per TB1.")
        self.assertEqual([r["verdict"] for r in out], ["ESCALATE", "ESCALATE"])

    def test_missing_and_bad_rows_escalate(self):
        rows = [FRAMES, FRAMES, FRAMES]
        text = HEADER + "| 1 | DECIDE | bigger frames | TB1 | ui |\n| 3 | MAYBE | A | TB1 | ui | x |\n"
        out = self.judge(rows, text)
        self.assertEqual([r["verdict"] for r in out], ["ESCALATE"] * 3)

    def test_escalate_stays_escalate(self):
        out = self.judge([FRAMES], reply(["ESCALATE", "", "", "ui", "unsure"]))
        self.assertEqual(out[0]["verdict"], "ESCALATE")


class Log(Base):
    def test_csv_columns_and_ids(self):
        self.judge([FRAMES, FRAMES], reply(["DECIDE", "bigger frames", "TB1", "ui", "x"],
                                           ["ESCALATE", "", "", "visual", "unsure"]))
        ids = tj.log([{"question": "q", "options": ["a"], "pick": "a", "rules": ["P1"], "domain": "visual",
                       "verdict": "DECIDE"}], "second", path=self.csv)
        self.assertEqual(ids, ["taste-3"])
        with self.csv.open(encoding="utf-8", newline="") as fh:
            rd = csv.DictReader(fh)
            rows = list(rd)
            cols = rd.fieldnames
        for c in ("date", "run", "domain", "question", "options", "taste_pick", "rules",
                  "designer_pick", "match", "id", "voted"):
            self.assertIn(c, cols)
        self.assertEqual([r["id"] for r in rows], ["taste-1", "taste-2", "taste-3"])
        self.assertEqual(rows[0]["rules"], "TB1")
        self.assertEqual(rows[0]["taste_pick"], "bigger frames")
        self.assertEqual(json.loads(rows[0]["options"]), FRAMES["options"])
        self.assertEqual([r["verdict"] for r in rows], ["DECIDE", "ESCALATE", "DECIDE"])
        self.assertEqual({r["voted"] for r in rows} | {r["designer_pick"] for r in rows}, {""})
        self.assertEqual(self.csv.read_text(encoding="utf-8").count("id,date"), 1)


if __name__ == "__main__":
    unittest.main()
