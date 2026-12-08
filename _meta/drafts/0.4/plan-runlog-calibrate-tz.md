---
author: orchestrator
type: plan
status: done
description: "runlog.py --calibrate 2026-12-01 crashed comparing a naive bare date with aware log times; parse_ts now reads an offset-less time as UTC"
---

# Plan: runlog --calibrate accepts a bare date

## Goal and done

As the designer, I want `python -I _tools/runlog.py --calibrate 2026-12-01` to print the calibration, so that I can work out tokens per 1% of weekly usage from a plain date.

Seen 2026-12-08: it crashed with `can't compare offset-naive and offset-aware datetimes` at `_tools/runlog.py:154-155`. `parse_ts("2026-12-01")` returned a naive datetime, while the log's `start` times (`...Z`) and the default `until` (`datetime.now(timezone.utc)`) are aware.

1. `parse_ts` returns an aware datetime for every input; a time with no offset is read as UTC.
2. `calibrate("2026-12-01", "2026-12-04")` counts only the runs inside the span and reads the usage readings around it.
3. `calibrate("2026-12-01")` with no UNTIL (the reported command) runs without the crash.

## Read first

- `_tools/runlog.py:76-77` (`parse_ts`), `:148-166` (`calibrate`), `:80-100` (`usage_at`, also compares with `parse_ts` results).
- `_tools/test_generate.py:251` (how other tests read the log from a temp root).

## Tasks

- T1 `_tools/runlog.py`: `parse_ts` adds `tzinfo=timezone.utc` when the parsed time has none. One place fixes `calibrate` and `usage_at`.
- T2 `_tools/test_runlog.py` (new): a temp root with a two-row log and two readings; tests for criteria 1-3.

Single step: no checkpoints.

## Checkpoints

None (single-step change).

## How to run it

The lead edits the two files and runs `python -I _tools/py_tests.py` (all green), then commits.

## Proof

- Criterion 1: `test_parse_ts_bare_date_is_utc`. Breaking edit: drop the `t.replace(tzinfo=...)` branch (return `t`), and the test fails.
- Criteria 2-3: `test_calibrate_with_bare_dates`, `test_calibrate_bare_since_no_until`. The same breaking edit brings back the TypeError.
- Whole build: `python -I _tools/py_tests.py`, `python -I _tools/links.py`, `python -I _tools/consistency.py`.

## Progress

- 2026-12-08: T1 and T2 built; `py_tests.py --only runlog` 3/3 OK; full `py_tests.py` green before the commit.
