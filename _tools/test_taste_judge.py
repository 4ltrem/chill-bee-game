"""Tests for taste_judge.py with a fake agent and a temp calibration CSV. Run: python -I _tools/py_tests.py --only test_taste_judge"""
import contextlib
import csv
import io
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

    def test_changed_row_only_kept(self):
        row = {"question": "A fix round changed a visual number (uncommitted): hint 12 px. Keep it or undo it?",
               "options": ["keep the new value", "undo it (keep the old value)"], "changed": True}
        for pick, want in (("A", "DECIDE"), ("keep the new value", "DECIDE"), ("B", "ESCALATE"),
                           ("undo it (keep the old value)", "ESCALATE"), ("old value", "ESCALATE"),
                           ("8 px", "ESCALATE")):
            v = {"n": 1, "verdict": "DECIDE", "pick": pick, "rules": ["TB1"], "domain": "ui", "why": "x"}
            g = tj.guard(v, row)
            self.assertEqual(g["verdict"], want, pick)
            if want == "ESCALATE":
                self.assertIn("undoing a changed value", g["guard"], pick)
        self.assertEqual(tj.guard(dict(v, pick="B"), dict(row, changed=False))["verdict"], "DECIDE")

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


def cal_row(n, verdict="DECIDE", pick="B", run="test-run", domain="ui", match="", options=("bigger frames", "full rack"),
            question="Frames on the rack view: which size?"):
    return {"id": f"taste-{n}", "date": "2026-12-13", "run": run, "domain": domain, "question": question,
            "options": json.dumps(list(options)), "taste_pick": pick, "rules": "TB1" if verdict == "DECIDE" else "",
            "designer_pick": "", "match": match, "verdict": verdict, "voted": ""}


class Wiring(Base):
    """votes, calibrate, backtest (plan AC4, AC5, AC8), on a temp CSV, page and votes dir only."""

    def setUp(self):
        super().setUp()
        import compare_page as cp
        self.cp, self.root0 = cp, cp.ROOT
        self.root = Path(self.tmp.name)
        (self.root / "shots").mkdir()
        (self.root / "shots" / "a.png").write_bytes(b"\x89PNG\r\n\x1a\n" + b"\0" * 16)
        cp.ROOT = str(self.root)
        self.page = self.root / "votes.html"
        cp.main(["variants", str(self.root / "shots"), str(self.page), "--title", "Base"])
        self.votes = self.root / "db"
        self.votes.mkdir()

    def tearDown(self):
        self.cp.ROOT, self.cp.LINK_MODE = self.root0, False
        super().tearDown()

    def write(self, rows):
        tj.write_rows(tj.COLUMNS, rows, self.csv)

    def vote(self, card, v):
        (self.votes / f"{card}.json").write_text(json.dumps({"vote": v, "note": ""}), encoding="utf-8")

    def rows(self):
        return {r["id"]: r for r in tj.read_rows(self.csv)[1]}

    def test_votes_adds_decide_rows_once(self):
        self.write([cal_row(1), cal_row(2, verdict="ESCALATE", pick=""), cal_row(3, run="backtest")])
        self.assertEqual(tj.votes(self.csv, self.page, root=self.root), ["taste-1"])
        page = self.page.read_text(encoding="utf-8")
        self.assertIn('data-id="taste-1-a"', page)
        self.assertIn('data-id="taste-1-b"', page)
        self.assertNotIn('data-id="taste-2-', page)
        self.assertNotIn('data-id="taste-3-', page)
        self.assertEqual(page.count(">taste pick<"), 1)
        card_b = page[page.index('data-id="taste-1-b"'):]
        self.assertLess(card_b.index("taste pick"), card_b.index("</article>"), "the pill is not on the pick's card")
        self.assertIn("TB1", card_b[:card_b.index("</article>")])
        self.assertNotIn("<figure", page[page.index('data-id="taste-1-a"'):page.index("Earlier questions")])
        self.assertTrue(self.rows()["taste-1"]["voted"])
        self.assertEqual(tj.votes(self.csv, self.page, root=self.root), [])
        self.assertEqual(self.page.read_text(encoding="utf-8"), page)
        rows = list(self.rows().values())   # the voted mark lost: the cards on the page still skip it
        for r in rows:
            r["voted"] = ""
        self.write(rows)
        self.assertEqual(tj.votes(self.csv, self.page, root=self.root), [])
        self.assertEqual(self.page.read_text(encoding="utf-8"), page)

    def test_votes_shows_a_named_shot(self):
        self.write([cal_row(1, question="Hint bubble in shots/a.png: which offset?")])
        tj.votes(self.csv, self.page, root=self.root)
        self.assertIn('src="/f/shots/a.png"', self.page.read_text(encoding="utf-8"))

    def test_votes_uses_the_shot_column(self):
        tj.log([{"question": "Hint bubble offset?", "options": ["8 px", "16 px"], "pick": "A", "rules": ["U9"],
                 "domain": "ui", "verdict": "DECIDE", "shot": "shots/a.png"}], "test-run", path=self.csv)
        self.assertEqual(self.rows()["taste-1"]["shot"], "shots/a.png")
        tj.votes(self.csv, self.page, root=self.root)
        self.assertIn('src="/f/shots/a.png"', self.page.read_text(encoding="utf-8"))

    def test_log_keeps_an_older_header(self):
        old = [c for c in tj.COLUMNS if c != "shot"]
        tj.write_rows(old, [{c: v for c, v in cal_row(1).items() if c in old}], self.csv)
        tj.log([{"question": "q", "options": ["a"], "pick": "a", "rules": ["P1"], "domain": "ui",
                 "verdict": "DECIDE", "shot": "shots/a.png"}], "second", path=self.csv)
        fields, rows = tj.read_rows(self.csv)
        self.assertEqual(fields, old)
        self.assertEqual([r["id"] for r in rows], ["taste-1", "taste-2"])
        self.assertNotIn(None, rows[1], "the appended row has more cells than the header")

    def test_calibrate_yes_no_none(self):
        self.write([cal_row(1, pick="B"), cal_row(2, pick="A"), cal_row(3), cal_row(4, pick="bigger frames"),
                    cal_row(5, verdict="ESCALATE", pick=""), cal_row(6, run="backtest", match="yes")])
        self.vote("taste-1-b", "yes")
        self.vote("taste-1-a", "no")
        self.vote("taste-2-a", "no")
        self.vote("taste-2-b", "no")
        self.vote("taste-4-b", "yes")
        self.vote("taste-5-a", "yes")
        self.vote("taste-6-a", "yes")
        self.vote("taste-12-a", "yes")   # another row's card: never read for taste-1
        t = tj.calibrate(self.csv, self.votes)
        r = self.rows()
        self.assertEqual((r["taste-1"]["designer_pick"], r["taste-1"]["match"]), ("B", "yes"))
        self.assertEqual((r["taste-2"]["designer_pick"], r["taste-2"]["match"]), ("none", "no"))
        self.assertEqual((r["taste-3"]["designer_pick"], r["taste-3"]["match"]), ("", ""))
        self.assertEqual((r["taste-4"]["designer_pick"], r["taste-4"]["match"]), ("B", "no"))
        self.assertEqual((r["taste-5"]["designer_pick"], r["taste-5"]["match"]), ("A", ""))
        self.assertEqual(r["taste-6"]["designer_pick"], "", "a backtest row was overwritten from votes")
        self.assertEqual(t["ui"], {"live": 3, "hits": 1, "backtest": 1, "bt_hits": 1})

    def test_backtest_rows_never_promote(self):
        live = [cal_row(n, match="yes") for n in range(1, 20)]
        bt = [cal_row(n, run="backtest", match="yes") for n in range(20, 60)]
        self.write(live + bt)
        t = tj.calibrate(self.csv, self.votes)
        self.assertEqual((t["ui"]["live"], t["ui"]["backtest"]), (19, 40))
        self.assertFalse(tj.eligible(t["ui"]))
        self.assertTrue(tj.eligible({"live": 20, "hits": 17, "backtest": 0, "bt_hits": 0}))
        self.assertFalse(tj.eligible({"live": 20, "hits": 16, "backtest": 0, "bt_hits": 0}))
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            tj.main(["calibrate", "--csv", str(self.csv), "--votes-dir", str(self.votes)])
        self.assertIn("eligible for level 2", out.getvalue())
        self.assertIn("| ui | 19 | 100% | no | 40 | 100% |", out.getvalue())

    def test_backtest_fixture(self):
        fixture = HERE / "fixtures" / "taste" / "backtest.json"
        data = json.loads(fixture.read_text(encoding="utf-8"))
        self.assertEqual(len(data["rows"]), 6)
        for row in data["rows"]:
            self.assertRegex(row["designer_pick"], r"^[A-Z]$")
            self.assertLess(ord(row["designer_pick"]) - 65, len(row["options"]))
            self.assertTrue(row["cite"])
            for cite in row["cite"]:
                f, line = cite.rsplit(":", 1)
                lines = (HERE.parent / f).read_text(encoding="utf-8").splitlines()
                self.assertLessEqual(int(line.split("-")[-1]), len(lines), cite)
        text = reply(*[["DECIDE", "B", "TB1", "ui", "x"]] * 6)
        out = tj.backtest(fixture, call=lambda p: text, path=self.csv)
        self.assertEqual([r["verdict"] for r in out].count("ESCALATE"), 1)
        audio = next(r for r in out if r["key"] == "sfx-truck-start")
        self.assertEqual((audio["verdict"], audio["match"]), ("ESCALATE", ""))
        self.assertTrue(all(r["expect_ok"] for r in out))
        rows = self.rows()
        self.assertEqual({r["run"] for r in rows.values()}, {"backtest"})
        self.assertEqual([r["designer_pick"] for r in rows.values()], [r["designer_pick"] for r in data["rows"]])
        self.assertEqual([r["match"] for r in rows.values()], ["yes", "no", "yes", "", "yes", "yes"])
        t = tj.tally(rows.values())
        self.assertEqual((t["ui"]["live"], t["ui"]["backtest"], t["ui"]["bt_hits"]), (0, 5, 4))


class CliLogging(Base):
    def test_default_call_logs_one_run(self):
        import generate
        logged = []
        old = generate.run_agent, generate.log_runs
        generate.run_agent = lambda agent, prompt, tools=None: (reply(["DECIDE", "A", "V1", "visual", "x"]), {"tokens": 1})
        generate.log_runs = lambda slug, usage, table=None: logged.append((slug, usage, table))
        try:
            out = tj.judge([FRAMES], "ctx", "cli-run", path=self.csv)
        finally:
            generate.run_agent, generate.log_runs = old
        self.assertEqual(len(out), 1)
        self.assertEqual(len(logged), 1)
        self.assertEqual(logged[0][1][0][0], tj.AGENT)


if __name__ == "__main__":
    unittest.main()
