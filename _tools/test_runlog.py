#!/usr/bin/env python3
"""Tests for runlog.py: --calibrate with a bare date (plan: _meta/drafts/0.4/plan-runlog-calibrate-tz.md).

    python -I _tools/test_runlog.py
"""
import csv
import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import runlog  # noqa: E402


class CalibrateTimezone(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        log = runlog.log_path(self.root)
        log.parent.mkdir(parents=True)
        with log.open("w", encoding="utf-8", newline="") as f:
            w = csv.DictWriter(f, fieldnames=runlog.FIELDS, lineterminator="\n")
            w.writeheader()
            for start, total in [("2026-12-02T10:00:00Z", "500"), ("2026-11-30T10:00:00Z", "999")]:
                w.writerow({"start": start, "table": "Subagent runs", "final_context": "10",
                            "total_processed": total})
        readings = runlog.readings_path(self.root)
        readings.parent.mkdir(parents=True)
        readings.write_text("\n".join(json.dumps(r) for r in [
            {"ts": "2026-11-30T23:00:00Z", "five_hour": 1, "seven_day": 10},
            {"ts": "2026-12-03T00:00:00Z", "five_hour": 2, "seven_day": 15}]) + "\n", encoding="utf-8")

    def tearDown(self):
        self.tmp.cleanup()

    def test_parse_ts_bare_date_is_utc(self):
        self.assertIsNotNone(runlog.parse_ts("2026-12-01").tzinfo)
        self.assertEqual(runlog.parse_ts("2026-12-01"), runlog.parse_ts("2026-12-01T00:00:00Z"))

    def test_calibrate_with_bare_dates(self):
        c = runlog.calibrate("2026-12-01", "2026-12-04", root=self.root)
        self.assertEqual(c["runs"], 1)
        self.assertEqual(c["subagent_total"], 500)
        self.assertEqual(c["seven_day"], (10, 15))

    def test_calibrate_bare_since_no_until(self):
        c = runlog.calibrate("2026-12-01", root=self.root)  # until = now (aware): the reported crash
        self.assertEqual(c["runs"], 1)


if __name__ == "__main__":
    unittest.main()
